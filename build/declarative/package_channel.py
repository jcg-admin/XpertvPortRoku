"""Fachada del target histórico activo y empaquetado experimental admitido."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory
import zipfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'research'))
import packages


def identity(data):
    return {'bytes': len(data), 'sha256': hashlib.sha256(data).hexdigest()}


def inventory(stage):
    return {name: {'size': len(data), 'sha256': identity(data)['sha256']}
            for name, data in packages.members(stage)}


def historical(name, output):
    """Sólo traduce la interfaz: W01 conserva construcción y aceptación."""
    artifacts = dict(zip(packages.REFERENCES, ('ART-003', 'ART-004')))
    if name not in artifacts:
        raise ValueError('Perfil histórico no reconocido')
    subprocess.run(['bash', str(ROOT/'build/historical-zip.sh'), artifacts[name],
                    str(Path(output).absolute())], check=True)


def pack(stage, output, authorization, digest, revision, profile):
    stage, output, authorization = (Path(p).absolute() for p in
                                     (stage, output, authorization))
    for path in (stage, output, authorization):
        if path.resolve() != path:
            raise ValueError(f'Ruta indirecta: {path}')
    if not stage.is_dir() or not output.parent.is_dir():
        raise ValueError('Se requieren directorios existentes')
    if output.is_relative_to(stage) or output.exists():
        raise ValueError('Destino nuevo externo al staging requerido')
    raw = authorization.read_bytes()
    if not re.fullmatch('[a-f0-9]{64}', digest) or identity(raw)['sha256'] != digest:
        raise ValueError('Identidad de autorización distinta')
    record = json.loads(raw)
    if not re.fullmatch('[a-f0-9]{40}', revision) or (record['revision'], record['profile']) != (revision, profile):
        raise ValueError('Revisión o perfil no autorizado')
    subprocess.run(['git', '-C', str(ROOT), 'merge-base', '--is-ancestor',
                    revision, 'HEAD'], check=True)
    expected = record['inputs']
    if inventory(stage) != expected:
        raise ValueError('Identidades de entrada distintas')
    # Copiar sólo miembros adjudicados y verificar nuevamente en privado.
    with TemporaryDirectory(dir=output.parent) as directory:
        private = Path(directory)/'inputs'; private.mkdir()
        for name, data in packages.members(stage):
            dest = private/name
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(data)
        if inventory(private) != expected:
            raise ValueError('Identidades de entrada privadas distintas')
        temporary = Path(directory)/'Channel.zip'
        packages.build(private, temporary)
        with zipfile.ZipFile(temporary) as archive:
            if archive.testzip() is not None:
                raise ValueError('CRC incorrecto')
            names = archive.namelist()
            if len(names) != len(set(names)):
                raise ValueError('Entradas duplicadas')
            actual = {name: {'size': len(data), 'sha256': identity(data)['sha256']}
                      for name in names for data in [archive.read(name)]}
            if actual != expected:
                raise ValueError('Contenido ZIP distinto de entradas')
        actual = identity(temporary.read_bytes())
        if actual != record['output']:
            raise ValueError('Identidad de salida distinta')
        # Enlace exclusivo en el mismo sistema de archivos: no reemplazo.
        os.link(temporary, output)
    return actual


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('stage', nargs='?'); p.add_argument('output', nargs='?')
    p.add_argument('authorization', nargs='?')
    p.add_argument('--authorization-sha256'); p.add_argument('--revision'); p.add_argument('--profile')
    p.add_argument('--historical', choices=packages.REFERENCES); p.add_argument('--destination')
    a = p.parse_args()
    if a.historical:
        if not a.destination or any((a.stage,a.output,a.authorization,a.authorization_sha256,a.revision,a.profile)):
            p.error('Indicar únicamente perfil histórico y destino')
        historical(a.historical,a.destination)
    else:
        if not all((a.stage,a.output,a.authorization,a.authorization_sha256,a.revision,a.profile)) or a.destination:
            p.error('Indicar staging, destino, autorización, digest, revisión y perfil')
        print(json.dumps(pack(a.stage,a.output,a.authorization,a.authorization_sha256,a.revision,a.profile)))

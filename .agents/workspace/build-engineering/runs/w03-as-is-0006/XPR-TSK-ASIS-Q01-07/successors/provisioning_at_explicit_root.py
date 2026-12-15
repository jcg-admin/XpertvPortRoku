"""Recepción y aprovisionamiento por lote, sin recuperación implícita."""

import argparse
import hashlib
from hashlib import sha256
import json
import os
from pathlib import Path, PurePosixPath
import shutil
import subprocess
import sys
import tarfile
import tempfile
import urllib.request
import zipfile


def explicit_repository_root(value):
    """Exige una raíz explícita con marcadores del repositorio."""
    if not value:
        raise ValueError('repository_root_required')
    root = Path(value)
    if not root.is_absolute() or not root.is_dir():
        raise ValueError('repository_root_invalid')
    root = root.resolve()
    if not (root / 'uv.lock').is_file() or not (root / 'build').is_dir():
        raise ValueError('repository_root_markers_missing')
    return root


def relative_location(relative):
    """Rechaza localizadores no canónicos antes de cualquier lectura."""
    name = PurePosixPath(relative)
    if (name.is_absolute() or '..' in name.parts or not name.parts
            or str(name) != relative or '\\' in relative):
        raise ValueError('relative_location_invalid')
    return name


def verified_bytes(root, relative, expected):
    """Lee una ruta exacta, sin fallback, y verifica los bytes leídos."""
    name = relative_location(relative)
    root = Path(root).resolve()
    target = root.joinpath(*name.parts)
    if not target.resolve().is_relative_to(root):
        raise ValueError('location_outside_root')
    if any(root.joinpath(*name.parts[:index]).is_symlink()
           for index in range(1, len(name.parts) + 1)):
        raise ValueError('location_symlink')
    if not target.is_file():
        raise ValueError('destination_missing')
    payload = target.read_bytes()
    if sha256(payload).hexdigest() != expected:
        raise ValueError('identity_mismatch')
    return payload


ROOT = explicit_repository_root(
    os.environ.get('XPR_REPOSITORY_ROOT'))
HERE = Path(__file__).resolve().parent
INVENTORY = ROOT / (
    '.agents/workspace/build-engineering/runs/'
    'historical-x02-provisioning/x02-1.0.1/acquisition-inventory.json'
)
INVENTORY_SHA = '166094ff310abd8f7852468d04152e073d62a26412e499d5c8d5d037711585e0'


def digest(path, algorithm='sha256'):
    """Calcula la huella del archivo con el algoritmo solicitado."""
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, algorithm).hexdigest()


def safe_path(root, name):
    """Comprueba que la ruta del lote no escape ni use enlaces."""
    relative = PurePosixPath(name)
    if (relative.is_absolute() or '..' in relative.parts or not relative.parts
            or str(relative) != name or '\\' in name):
        raise ValueError(f'Ruta inválida: {name}')
    path = root / name
    if any(p.is_symlink() for p in (path, *path.parents)):
        raise ValueError(f'Enlace no permitido: {name}')
    if not path.resolve().is_relative_to(root.resolve()):
        raise ValueError(f'Ruta fuera del lote: {name}')
    return path


def select(rows, groups, group):
    """Valida la cobertura del inventario y selecciona el lote."""
    required = {r['file']: r for r in rows if r['required']}
    if len(required) != sum(r['required'] for r in rows):
        raise ValueError('Inventario duplicado')
    for names in groups.values():
        if not names or len(names) != len(set(names)):
            raise ValueError('Lote vacío o duplicado')
    covered = set().union(*(set(names) for names in groups.values()))
    if covered != set(required):
        raise ValueError('Cobertura global incorrecta')
    if group != 'all' and group not in groups:
        raise ValueError('Lote desconocido')
    return [required[n] for n in sorted(covered if group == 'all'
                                       else groups[group])]


def read_inventory_document(root, relative, expected):
    """Lee la instantánea fijada, conservando el diagnóstico histórico."""
    try:
        payload = verified_bytes(root, relative, expected)
    except ValueError as error:
        if str(error) == 'identity_mismatch':
            raise ValueError('Inventario original alterado') from error
        raise
    return json.loads(payload)


def load():
    """Interpreta el inventario verificado y conserva la selección previa."""
    rows = read_inventory_document(
        ROOT, INVENTORY.relative_to(ROOT).as_posix(), INVENTORY_SHA)
    proposal = json.loads((HERE/'lots.json').read_text())
    if proposal['source_inventory_sha256'] != INVENTORY_SHA:
        raise ValueError('Propuesta no corresponde al inventario')
    groups = proposal['groups']
    expected = {}
    for tool in ('brs', 'bsc'):
        expected[tool] = {r['file'] for r in rows if r['required'] and any(
            u['tool'] == tool and u['linux_x64'] for u in r.get('uses', []))}
    expected['python_wheels'] = {r['file'] for r in rows
                                 if r['required'] and r['kind'] == 'wheel'}
    expected['dotnet_and_net48'] = {'binary/net48.nupkg',
                                   'binary/dotnet-sdk-8.0.428-linux-x64.tar.gz'}
    expected['ilspy'] = {'binary/ilspycmd.9.1.0.7988.nupkg'}
    expected['plantuml'] = {'binary/plantuml-1.2025.4.jar'}
    if {k: set(v) for k, v in groups.items()} != expected:
        raise ValueError('Lote no corresponde al cierre inventariado')
    select(rows, groups, 'all')
    return rows, groups


def receive(rows, root):
    """Comprueba los archivos recibidos y devuelve sus identidades."""
    result = []
    for row in rows:
        path = safe_path(root, row['file'])
        if not path.is_file():
            raise ValueError(f'Falta {row["file"]}')
        if 'size' in row and path.stat().st_size != row['size']:
            raise ValueError(f'Tamaño incorrecto: {row["file"]}')
        if not row['hashes'] or any(digest(path, algo) != value
                                   for algo, value in row['hashes'].items()):
            raise ValueError(f'Hash incorrecto: {row["file"]}')
        result.append({'file': row['file'], 'state': 'verified_bytes_only',
                       'size': path.stat().st_size, 'sha256': digest(path)})
    return result


def approve(receipt, records):
    """Exige adjudicación de custodia y licencia por archivo."""
    for row in receipt:
        record = records.get(row['file'], {})
        if (record.get('sha256') != row['sha256']
                or record.get('license_disposition') not in
                ('authorized_install', 'authorized_redistribution')
                or not record.get('license') or not record.get('notice')):
            raise ValueError(f'Custodia no adjudicada: {row["file"]}')


def run(command, **kwargs):
    """Ejecuta un comando y exige su terminación satisfactoria."""
    return subprocess.run([str(c) for c in command], check=True, **kwargs)


def install_node(tool, locks, dest, payload, rows):
    """Instala un lote Node aislado a partir de los locks y originales."""
    folder = dest / ('.xpr' if tool == 'brs' else '.roku-tools')
    folder.mkdir(parents=True)
    for name in ('package.json', 'package-lock.json'):
        shutil.copyfile(locks/tool/name, folder/name)
    cache = dest/'.cache'
    for row in rows:
        run(['npm', 'cache', 'add', safe_path(payload, row['file']),
             '--offline', '--cache', cache], cwd=folder)
    run(['npm', 'ci', '--offline', '--ignore-scripts', '--no-audit',
         '--no-fund', '--cache', cache], cwd=folder)
    with (folder/'installed.json').open('w') as stream:
        run(['npm', 'ls', '--all', '--json', '--offline', '--cache', cache],
            cwd=folder, stdout=stream)
    run([folder/'node_modules/.bin'/tool, '--version'], cwd=folder)
    for name in ('package.json', 'package-lock.json'):
        if digest(folder/name) != digest(locks/tool/name):
            raise ValueError(f'Lock modificado: {name}')


def check_tags(python, payload, rows):
    """Comprueba las etiquetas de ruedas contra el anfitrión autorizado."""
    # Importar packaging desde su rueda universal previamente verificada.
    wheel = next(safe_path(payload, r['file']) for r in rows
                 if r.get('package') == 'packaging')
    script = '''import sys, platform, zipfile
sys.path.insert(0, sys.argv[1])
from packaging.tags import sys_tags, parse_tag
from packaging.utils import parse_wheel_filename
assert sys.version_info[:2] == (3, 12)
assert sys.platform == 'linux' and platform.machine() == 'x86_64'
valid = set(sys_tags())
for name in sys.argv[2:]:
    from pathlib import Path
    tags = parse_wheel_filename(Path(name).name)[3]
    with zipfile.ZipFile(name) as archive:
        member, = [n for n in archive.namelist() if n.endswith('.dist-info/WHEEL')]
        metadata = archive.read(member).decode()
    declared = set().union(*(parse_tag(line[5:].strip()) for line in metadata.splitlines() if line.startswith('Tag: ')))
    if tags != declared or not tags & valid:
        raise SystemExit('Tag incompatible: ' + name)
    print(Path(name).name, 'compatible')
'''
    run([python, '-I', '-c', script, wheel,
         *(safe_path(payload, r['file']) for r in rows)])


def install_python(python, dest, payload, rows):
    """Prepara el entorno Python aislado y verifica los locks."""
    check_tags(python, payload, rows)
    dest.mkdir()
    for name in ('pyproject.toml', 'uv.lock', '.python-version'):
        shutil.copyfile(ROOT/name, dest/name)
    env = dict(os.environ, UV_PYTHON_DOWNLOADS='never', UV_OFFLINE='1',
               UV_CACHE_DIR=str(dest/'cache'),
               UV_PROJECT_ENVIRONMENT=str(dest/'venv'))
    for key in ('VIRTUAL_ENV', 'PYTHONPATH', 'PYTHONHOME'):
        env.pop(key, None)
    # La URL de la rueda en uv.lock no se sustituye con --find-links.
    # Poblar el ambiente por hashes y exigir después el control locked.
    requirements = dest/'requirements.txt'
    requirements.write_text(''.join(
        f'{r["package"]}=={r["version"]} --hash=sha256:{r["hashes"]["sha256"]}\n'
        for r in rows))
    run(['uv', 'venv', '--offline', '--python', python, dest/'venv'],
        cwd=dest, env=env)
    run(['uv', 'pip', 'sync', '--offline', '--no-index', '--find-links',
         payload/'wheels', '--require-hashes', '--python',
         dest/'venv/bin/python', requirements], cwd=dest, env=env)
    run(['uv', 'sync', '--locked', '--offline', '--no-build',
         '--python', python, '--find-links', payload/'wheels'], cwd=dest, env=env)
    for name in ('pyproject.toml', 'uv.lock', '.python-version'):
        if digest(dest/name) != digest(ROOT/name):
            raise ValueError(f'Autoridad modificada: {name}')
    run([dest/'venv/bin/python', '-I', '-c',
         'import dnfile, dncil, pefile, networkx, sphinx, furo, psutil, m3u8'])
    run(['uv', 'pip', 'check', '--offline', '--python', dest/'venv/bin/python'],
        env=env)


def install_dotnet(dest, payload):
    """Extrae el SDK en un destino nuevo y verifica las referencias."""
    dest.mkdir()
    sdk = dest/'dotnet'
    sdk.mkdir()
    with tarfile.open(payload/'binary/dotnet-sdk-8.0.428-linux-x64.tar.gz') as tar:
        tar.extractall(sdk, filter='data')
    downloads = dest/'downloads'
    downloads.mkdir()
    shutil.copyfile(payload/'binary/net48.nupkg', downloads/'net48.nupkg')
    for line in (ROOT/'build/toolchain/compiler.sha256').read_text().splitlines():
        sha, name = line.split()
        if digest(sdk/name) != sha:
            raise ValueError(f'Compilador incorrecto: {name}')
    with zipfile.ZipFile(downloads/'net48.nupkg') as archive:
        if not any(n.endswith('/mscorlib.dll') for n in archive.namelist()):
            raise ValueError('Faltan referencias net48')
    env = dict(os.environ, DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(dest/'home'),
               DOTNET_CLI_TELEMETRY_OPTOUT='1', DOTNET_NOLOGO='1',
               DOTNET_SKIP_FIRST_TIME_EXPERIENCE='1', DOTNET_CLI_WORKLOAD_UPDATE_NOTIFY_DISABLE='true')
    result = subprocess.check_output([sdk/'dotnet', '--version'], cwd=ROOT,
                                     env=env, text=True).strip()
    if result != '8.0.428':
        raise ValueError('SDK incompatible')
    run([sdk/'dotnet', sdk/'sdk/8.0.428/Roslyn/bincore/csc.dll', '-version'], env=env)


def verify_locks(root, identities):
    """Comprueba las identidades fijadas de los archivos de autoridad."""
    for name, expected in identities.items():
        if digest(safe_path(root, name)) != expected:
            raise ValueError(f'Autoridad modificada: {name}')


def host_gate(group, approval):
    """Exige las condiciones adjudicadas del anfitrión para el lote."""
    host = approval.get('host', {})
    if sys.platform != 'linux' or os.uname().machine != 'x86_64':
        raise ValueError('Se requiere Linux x86-64')
    if host.get('platform') != 'linux-x86_64' or not host.get('abi_disposition'):
        raise ValueError('ABI anfitriona no adjudicada')
    if group in ('brs', 'bsc'):
        for tool, major in [('node', 'v24.'), ('npm', '11.')]:
            version = subprocess.check_output([tool, '--version'], text=True).strip()
            if version != host.get(tool) or not version.startswith(major):
                raise ValueError(f'Versión no adjudicada: {tool} {version}')
    elif group == 'python_wheels':
        python = host['python_path']
        version = subprocess.check_output([python, '--version'], text=True).strip()
        uv = subprocess.check_output(['uv', '--version'], text=True).strip()
        if (version != host.get('python') or not version.startswith('Python 3.12.')
                or uv.split()[:2] != ['uv', '0.13.9'] or uv != host.get('uv')):
            raise ValueError('Python/uv no adjudicados')


def acquire(rows, dest):
    """Recupera originales HTTPS solo bajo autorización de adquisición."""
    # Ejecutar solamente en un ambiente de adquisición autorizado.
    for row in rows:
        path = safe_path(dest, row['file'])
        if path.exists():
            receive([row], dest)
            continue
        path.parent.mkdir(parents=True, exist_ok=True)
        if path.with_name(path.name + '.part').exists():
            raise ValueError('Archivo parcial previo; revisar custodia')
        partial = path.with_name(path.name + '.part')
        if not row['url'].startswith('https://'):
            raise ValueError('Origen no HTTPS')
        try:
            with urllib.request.urlopen(row['url'], timeout=60) as src:
                if not src.url.startswith('https://'):
                    raise ValueError('Redirección no HTTPS')
                with partial.open('xb') as output:
                    shutil.copyfileobj(src, output)
            if ('size' in row and partial.stat().st_size != row['size']) or any(
                    digest(partial, alg) != value for alg, value in row['hashes'].items()):
                raise ValueError(f'Identidad incorrecta: {row["file"]}')
            partial.rename(path)
        except BaseException:
            if partial.is_file():
                partial.unlink()
            raise
    return receive(rows, dest)


def main():
    """Interpreta la acción solicitada y aplica las guardas de custodia."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action', choices=['receive', 'acquire', 'install'])
    parser.add_argument('group')
    parser.add_argument('payload', type=Path)
    parser.add_argument('--dest', type=Path)
    parser.add_argument('--approval', type=Path)
    parser.add_argument('--approval-sha256')
    args = parser.parse_args()
    rows, groups = load()
    selected = select(rows, groups, args.group)
    if args.action == 'acquire':
        result = acquire(selected, args.payload.absolute())
    else:
        result = receive(selected, args.payload.absolute())
    print(json.dumps(result, indent=2), flush=True)
    if args.action != 'install':
        return
    if not args.approval or not args.approval_sha256 or not args.dest:
        raise ValueError('Se requiere adjudicación SHA-256 y destino nuevo')
    if digest(args.approval) != args.approval_sha256:
        raise ValueError('Identidad de adjudicación incorrecta')
    approval = json.loads(args.approval.read_text())
    if approval.get('inventory_sha256') != INVENTORY_SHA:
        raise ValueError('Adjudicación de otro inventario')
    approve(result, approval['files'])
    verify_locks(ROOT, json.loads((HERE/'lock-identities.json').read_text()))
    host_gate(args.group, approval)
    dest = args.dest.absolute()
    if dest.exists() or dest.is_symlink():
        raise ValueError('Destino no nuevo')
    # Copia privada de originales verificados; no consumir archivos externos
    # que puedan ser reemplazados entre la recepción y la instalación.
    with tempfile.TemporaryDirectory(prefix='xpr-verified-') as temporary:
        stage = Path(temporary)
        for row in selected:
            path = stage/row['file']
            path.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(safe_path(args.payload.absolute(), row['file']), path)
        approve(receive(selected, stage), approval['files'])
        if args.group in ('brs', 'bsc'):
            install_node(args.group, ROOT/'build/toolchain', dest, stage, selected)
        elif args.group == 'python_wheels':
            install_python(approval['host']['python_path'], dest, stage, selected)
        elif args.group == 'dotnet_and_net48':
            install_dotnet(dest, stage)
        else:
            raise ValueError('Instalador de este lote aún no cualificado')


if __name__ == '__main__':
    main()

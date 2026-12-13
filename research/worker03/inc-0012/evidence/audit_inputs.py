"""Contrasta distribuciones originales sin extraer ni ejecutar su código."""
import argparse
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import stat
import tarfile
import zipfile
import xml.etree.ElementTree as ET


def sha(data):
    return hashlib.sha256(data).hexdigest()


def file_sha(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def check_digest(path, expected):
    if file_sha(path) != expected:
        raise ValueError('Distribución distinta de la identidad esperada')


def relative(name):
    path = PurePosixPath(name)
    if (path.is_absolute() or '..' in path.parts or '\\' in name
            or not path.parts):
        raise ValueError('Ruta no admitida: ' + name)
    return path


def compare_node(archive, root, expected, prefix):
    check_digest(archive, expected)
    root = root.absolute()
    if root.resolve() != root or not root.is_dir():
        raise ValueError('Raíz indirecta o inexistente')
    rows, differences, seen = [], [], set()
    with tarfile.open(archive) as source:
        for member in source:
            path = relative(member.name)
            if path.parts[0] != prefix or path in seen:
                raise ValueError('Miembro duplicado o fuera de distribución')
            seen.add(path)
            if len(path.parts) == 1:
                if not member.isdir():
                    raise ValueError('Raíz de archivo inválida')
                continue
            rel = PurePosixPath(*path.parts[1:])
            target = root / str(rel)
            if target.parent.resolve() != target.parent:
                raise ValueError('Ancestro indirecto: ' + str(rel))
            if member.isdir():
                if not target.is_dir() or target.is_symlink():
                    differences.append({'path': str(rel), 'kind': 'directory'})
                continue
            row = {'path': str(rel)}
            if member.isfile():
                row.update(kind='file', size=member.size,
                           sha256=hashlib.file_digest(source.extractfile(member),
                                                      'sha256').hexdigest())
                valid = (target.is_file() and not target.is_symlink()
                         and target.stat().st_size == member.size
                         and file_sha(target) == row['sha256'])
                row['observed_mode'] = (stat.S_IMODE(target.stat().st_mode)
                                        if valid else None)
            elif member.issym():
                # Sólo se compara el enlace; no se ejecuta ni se extrae.
                row.update(kind='symlink', target=member.linkname)
                valid = target.is_symlink() and os.readlink(target) == member.linkname
                if valid and not target.resolve(strict=True).is_relative_to(root):
                    raise ValueError('Enlace que escapa de distribución')
            else:
                raise ValueError('Tipo de miembro no admitido')
            row['match'] = valid
            if not valid:
                differences.append(row)
            rows.append(row)
    names = {r['path'] for r in rows}
    extras = sorted(p.relative_to(root).as_posix() for p in root.rglob('*')
                    if (p.is_file() or p.is_symlink())
                    and p.relative_to(root).as_posix() not in names)
    npm_extras = [p for p in extras if p.startswith('lib/node_modules/npm/')]
    return {'archive_sha256': expected, 'archive_size': archive.stat().st_size,
            'root': str(root), 'files': sum(r['kind']=='file' for r in rows),
            'links': sum(r['kind']=='symlink' for r in rows),
            'differences': differences, 'extras': extras, 'npm_extras': npm_extras,
            'writable_by_group_or_other': sum(bool((r.get('observed_mode') or 0) & 0o022) for r in rows),
            'npm_file_count': sum(r['kind']=='file' and r['path'].startswith('lib/node_modules/npm/') for r in rows),
            'matched': not differences and not npm_extras,
            'rows': sorted(rows, key=lambda r:r['path'])}


def inspect_net48(archive, expected, profile):
    check_digest(archive, expected)
    with zipfile.ZipFile(archive) as source:
        names = source.namelist()
        for name in names:
            relative(name)
        if len(set(names)) != len(names) or source.testzip() is not None:
            raise ValueError('Duplicado o CRC incorrecto')
        nuspec = [name for name in names if name.endswith('.nuspec')]
        if len(nuspec) != 1:
            raise ValueError('nuspec ambiguo')
        root = ET.fromstring(source.read(nuspec[0]))
        metadata = root.find('{*}metadata')
        package = {key: metadata.findtext('{*}'+key)
                   for key in ('id','version','licenseUrl','projectUrl')}
        if (package['id'],package['version']) != ('Microsoft.NETFramework.ReferenceAssemblies.net48','1.0.3'):
            raise ValueError('Identidad NuGet incorrecta')
        refs = {}
        for program in ('Bridge','Installer'):
            refs[program] = []
            for name in profile['shared']+profile[program]:
                path = 'build/.NETFramework/v4.8/'+name+'.dll'
                data = source.read(path)
                if not data.startswith(b'MZ'):
                    raise ValueError('Referencia sin cabecera PE')
                refs[program].append({'name':name,'path':path,'size':len(data),'sha256':sha(data)})
        return {'archive_sha256':expected,'size':archive.stat().st_size,
                'package':package,'members':len(names),'crc':'PASS',
                'dlls':sum(n.lower().endswith('.dll') for n in names),
                'signature_present':'.signature.p7s' in names,
                'signature_verified':False,'targets_executed':False,
                'references':refs,'state':'verified_bytes_pending_admission'}


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('kind', choices=['node','net48'])
    p.add_argument('archive',type=Path)
    p.add_argument('expected')
    p.add_argument('argument',type=Path)
    a = p.parse_args()
    result = (compare_node(a.archive,a.argument,a.expected,'node-v22.16.0-linux-x64')
              if a.kind=='node' else inspect_net48(a.archive,a.expected,json.loads(a.argument.read_text())))
    print(json.dumps(result,indent=2,ensure_ascii=False))
    if a.kind=='node' and not result['matched']:
        raise SystemExit(1)

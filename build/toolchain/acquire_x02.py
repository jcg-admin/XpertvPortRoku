"""Adquiere originales fijados o verifica un lote, sin instalar paquetes."""
import argparse
import hashlib
import json
import pathlib
import subprocess
import tempfile
from urllib.parse import urlsplit

ALLOWED = {'registry.npmjs.org', 'files.pythonhosted.org',
           'builds.dotnet.microsoft.com', 'api.nuget.org',
           'repo.maven.apache.org'}


def sha(path, algorithm='sha256'):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, algorithm).hexdigest()


def selected(plan, lots):
    entries = {r['file']: r for r in plan['entries']}
    if len(entries) != plan['required_unique']:
        raise ValueError('Inventario inconsistente')
    names = (set(entries) if 'all' in lots else
             set().union(*(set(plan['lots'][lot]['files']) for lot in lots)))
    return [entries[n] for n in sorted(names)]


def safe_path(root, name):
    p = pathlib.PurePosixPath(name)
    if p.is_absolute() or '..' in p.parts or '\\' in name:
        raise ValueError('Ruta no autorizada')
    target = root.joinpath(*p.parts)
    if any(x.is_symlink() for x in (target, *target.parents)
           if x == root or x.is_relative_to(root)):
        raise ValueError('Enlace simbólico no autorizado')
    return target


def verify(row, root):
    path = safe_path(root, row['file'])
    if not path.is_file():
        return None
    if ('size' in row and path.stat().st_size != row['size']) or any(
            sha(path, a) != h for a, h in row['hashes'].items()):
        raise ValueError('Identidad incorrecta: ' + row['file'])
    return {'file': row['file'], 'sha256': sha(path),
            'size_bytes': path.stat().st_size}


def acquire(row, root):
    result = verify(row, root)
    if result is not None:
        return result
    url = urlsplit(row['url'])
    if url.scheme != 'https' or url.hostname not in ALLOWED:
        raise ValueError('Procedencia no autorizada')
    target = safe_path(root, row['file'])
    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=target.parent) as part:
        subprocess.run(['curl', '--proto', '=https', '--proto-redir',
                        '=https', '--fail', '--show-error', '--silent',
                        '--location', '--max-time', '900', '--output',
                        part.name, row['url']], check=True)
        path = pathlib.Path(part.name)
        if ('size' in row and path.stat().st_size != row['size']) or any(
                sha(path, a) != h for a, h in row['hashes'].items()):
            raise ValueError('Descarga con identidad incorrecta')
        import shutil
        with target.open('xb') as stream, path.open('rb') as source:
            shutil.copyfileobj(source, stream)
    return verify(row, root)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('plan', type=pathlib.Path)
    p.add_argument('payload', type=pathlib.Path)
    p.add_argument('mode', choices=['acquire', 'verify'])
    p.add_argument('lots', nargs='+')
    p.add_argument('--report', required=True, type=pathlib.Path)
    args = p.parse_args()
    plan = json.loads(args.plan.read_bytes())
    root = args.payload.absolute()
    rows = selected(plan, args.lots)
    results = []
    for row in rows:
        try:
            item = (acquire if args.mode == 'acquire' else verify)(row, root)
            results.append({**(item or {'file': row['file']}),
                            'status': 'verified_bytes_only' if item else
                            'missing'})
        except (ValueError, OSError, subprocess.SubprocessError) as error:
            results.append({'file': row['file'], 'status': 'failed',
                            'error': str(error)})
    report = {'plan_sha256': sha(args.plan), 'lots': args.lots,
              'required': len(rows), 'verified': sum(
                  r['status'] == 'verified_bytes_only' for r in results),
              'entries': results, 'license_approval': 'not_granted',
              'installation': 'not_executed'}
    args.report.parent.mkdir(parents=True, exist_ok=True)
    with args.report.open('x', encoding='utf-8') as stream:
        json.dump(report, stream, indent=2, ensure_ascii=False)
        stream.write('\n')
    return 0 if report['verified'] == len(rows) else 2


if __name__ == '__main__':
    raise SystemExit(main())

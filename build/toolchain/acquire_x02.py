"""Adquiere originales fijados o verifica un lote, sin instalar paquetes."""
import argparse
import hashlib
import json
import os
import stat
from contextlib import contextmanager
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
    """Rechaza rutas no canónicas y enlaces en toda la ascendencia."""
    root = pathlib.Path(root).absolute()
    p = pathlib.PurePosixPath(name)
    if (not p.parts or p.as_posix() != name or p.is_absolute() or
            '..' in p.parts or '..' in root.parts or '\\' in name):
        raise ValueError('Ruta no autorizada')
    target = root.joinpath(*p.parts)
    if any(x.is_symlink() for x in (target, *target.parents)):
        raise ValueError('Enlace simbólico no autorizado')
    return target


@contextmanager
def parent_directory(path, create=False):
    """Abre la ascendencia sin seguir enlaces; fija el directorio por fd."""
    flags = os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW
    fd = os.open(path.anchor, flags)
    try:
        for part in path.parts[1:-1]:
            if create:
                try:
                    os.mkdir(part, mode=0o700, dir_fd=fd)
                except FileExistsError:
                    pass
            next_fd = os.open(part, flags, dir_fd=fd)
            os.close(fd)
            fd = next_fd
        yield fd
    finally:
        os.close(fd)


@contextmanager
def open_original(root, name):
    """Lee exclusivamente un archivo regular, sin seguir enlaces."""
    path = safe_path(root, name)
    with parent_directory(path) as parent:
        fd = os.open(path.name, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK,
                     dir_fd=parent)
        with os.fdopen(fd, 'rb') as stream:
            if not stat.S_ISREG(os.fstat(stream.fileno()).st_mode):
                raise ValueError('Se requiere un archivo regular: ' + name)
            yield stream


def verify(row, root):
    try:
        with open_original(root, row['file']) as stream:
            before = os.fstat(stream.fileno())
            expected = row['hashes']
            if not expected:
                raise ValueError('Identidad ausente: ' + row['file'])
            hashes = {a: hashlib.new(a) for a in set(expected) | {'sha256'}}
            for block in iter(lambda: stream.read(1024 * 1024), b''):
                for digest in hashes.values():
                    digest.update(block)
            after = os.fstat(stream.fileno())
            if (before.st_size, before.st_mtime_ns, before.st_ctime_ns) != (
                    after.st_size, after.st_mtime_ns, after.st_ctime_ns):
                raise ValueError('Identidad modificada durante lectura')
            if ('size' in row and after.st_size != row['size']) or any(
                    hashes[a].hexdigest() != h for a, h in expected.items()):
                raise ValueError('Identidad incorrecta: ' + row['file'])
            return {'file': row['file'], 'sha256': hashes['sha256'].hexdigest(),
                    'size_bytes': after.st_size}
    except FileNotFoundError:
        return None


def acquire(row, root):
    result = verify(row, root)
    if result is not None:
        return result
    url = urlsplit(row['url'])
    if url.scheme != 'https' or url.hostname not in ALLOWED:
        raise ValueError('Procedencia no autorizada')
    target = safe_path(root, row['file'])
    # La descarga temporal no depende del árbol de custodia.
    with tempfile.NamedTemporaryFile() as part:
        subprocess.run(['curl', '--proto', '=https', '--proto-redir',
                        '=https', '--fail', '--show-error', '--silent',
                        '--location', '--max-time', '900', '--output',
                        part.name, row['url']], check=True)
        path = pathlib.Path(part.name)
        if ('size' in row and path.stat().st_size != row['size']) or any(
                sha(path, a) != h for a, h in row['hashes'].items()):
            raise ValueError('Descarga con identidad incorrecta')
        import shutil
        # No crear ni abrir destinos mediante ascendencias simbólicas.
        with parent_directory(target, create=True) as parent:
            flags = os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW
            fd = os.open(target.name, flags, 0o600, dir_fd=parent)
            with os.fdopen(fd, 'wb') as stream, path.open('rb') as source:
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

#!/usr/bin/env python3
"""Recupera los originales npm fijados por XPR, sin instalar ni ejecutar."""
import argparse
import hashlib
import io
import json
from pathlib import Path, PurePosixPath
import tarfile
from urllib.parse import urlparse
from urllib.request import urlopen

INVENTORY_SHA256 = 'ecc775dcd314f10b1bb7f2b01ea7b773d68753f543e9169a3178d85da52b6cb3'
LIMIT = 128 * 1024 * 1024


def digest(data, algorithm):
    return hashlib.new(algorithm, data).hexdigest()


def verify(data, record):
    if digest(data, 'sha512') != record['sha512']:
        raise ValueError('SHA-512 distinto: ' + record['filename'])
    if record['sha256'] and digest(data, 'sha256') != record['sha256']:
        raise ValueError('SHA-256 distinto: ' + record['filename'])
    with tarfile.open(fileobj=io.BytesIO(data), mode='r:gz') as archive:
        metadata = json.load(archive.extractfile('package/package.json'))
        if (metadata['name'], metadata['version']) != (
            record['name'], record['version']
        ):
            raise ValueError('Identidad npm distinta: ' + record['filename'])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--inventory', type=Path,
                        default=Path(__file__).with_name('npm-missing-214.json'))
    parser.add_argument('--output', type=Path, default=Path('xpr-npm-originals'))
    parser.add_argument('--lot', choices=('all', 'brs', 'bsc'), default='all')
    parser.add_argument('--plan', action='store_true')
    args = parser.parse_args()
    raw = args.inventory.read_bytes()
    if digest(raw, 'sha256') != INVENTORY_SHA256:
        raise ValueError('El inventario no coincide con la identidad adjudicada')
    rows = [r for r in json.loads(raw)['packages']
            if args.lot == 'all' or args.lot in r['lots']]
    print(f'Lote {args.lot}: {len(rows)} distribuciones pendientes')
    if args.plan:
        return
    for index, record in enumerate(rows, 1):
        rel = PurePosixPath(record['payload_path'])
        if rel.is_absolute() or '..' in rel.parts or rel.parts[0] != 'npm':
            raise ValueError('Ruta no autorizada')
        dest = args.output.joinpath(*rel.parts)
        if dest.exists():
            verify(dest.read_bytes(), record)
        else:
            url = urlparse(record['url'])
            if url.scheme != 'https' or url.netloc != 'registry.npmjs.org':
                raise ValueError('Origen no autorizado')
            with urlopen(record['url'], timeout=45) as response:
                final_url = urlparse(response.geturl())
                if (final_url.scheme, final_url.netloc) != (
                    'https', 'registry.npmjs.org'
                ):
                    raise ValueError('Redirección a un origen no autorizado')
                data = response.read(LIMIT + 1)
            if len(data) > LIMIT:
                raise ValueError('Distribución excede el límite de recepción')
            verify(data, record)
            dest.parent.mkdir(parents=True, exist_ok=True)
            with dest.open('xb') as stream:
                stream.write(data)
        print(f'{index}/{len(rows)} OK {record["filename"]}', flush=True)
    archive_path = args.output / f'xpr-npm-{args.lot}-originals.tar.gz'
    # Crear el expediente solo cuando todas las entradas del lote estén verificadas.
    with tarfile.open(archive_path, 'x:gz') as archive:
        for record in rows:
            rel = PurePosixPath(record['payload_path'])
            path = args.output.joinpath(*rel.parts)
            verify(path.read_bytes(), record)
            archive.add(path, arcname=rel.as_posix(), recursive=False)
    print(f'Expediente: {archive_path}')
    print('SHA-256:', digest(archive_path.read_bytes(), 'sha256'))


if __name__ == '__main__':
    main()

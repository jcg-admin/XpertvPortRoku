"""Recepción de originales fijados: no instala ni ejecuta distribuciones."""
import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import sys
import urllib.request
from urllib.parse import urlparse
import zipfile

PLAN_SHA256 = '42ab753ccb76065eda36e7c4dcd5cc7ded881fa1d80991c9a1a35d7cdcf0e3f7'
HOSTS = {'files.pythonhosted.org', 'repo.maven.apache.org'}
# Límite operativo de transferencia, no criterio institucional de admisión.
UNKNOWN_SIZE_LIMIT = 128 * 1024 * 1024


def sha(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest() if hasattr(hashlib, 'file_digest') else _hash(stream)


def _hash(stream):
    digest = hashlib.sha256()
    for block in iter(lambda: stream.read(1024 * 1024), b''):
        digest.update(block)
    return digest.hexdigest()


def safe_path(root, name):
    rel = PurePosixPath(name)
    if rel.is_absolute() or '..' in rel.parts or '\\' in name or ':' in name:
        raise ValueError('Ruta no autorizada')
    root = root.resolve()
    target = root.joinpath(*rel.parts)
    if target.resolve() != target:
        raise ValueError('Ruta indirecta')
    return target


def verify_original(path, entry):
    if not path.is_file() or path.is_symlink():
        raise ValueError('Original ausente o indirecto')
    size = path.stat().st_size
    if entry.get('size') is not None and size != entry['size']:
        raise ValueError('Tamaño incorrecto')
    digest = sha(path)
    if digest != entry['hashes']['sha256']:
        raise ValueError('SHA-256 incorrecto')
    with zipfile.ZipFile(path) as archive:
        if archive.testzip() is not None:
            raise ValueError('CRC incorrecto')
        members = len(archive.infolist())
        # Sólo inspección de nombres; no se extrae ni ejecuta nada.
        notices = [n for n in archive.namelist() if any(
            part.lower().startswith(('license', 'notice', 'copying'))
            for part in PurePosixPath(n).parts)]
    return {'size_bytes': size, 'sha256': digest, 'members': members,
            'crc': 'pass', 'notice_member_names': notices,
            'license_approval': 'not_granted'}


class ExactRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        if newurl != req.full_url:
            raise ValueError('Redirección a otra URL: revisar procedencia')
        return super().redirect_request(req, fp, code, msg, headers, newurl)


def download(entry, path, timeout):
    url = entry['url']
    parsed = urlparse(url)
    if parsed.scheme != 'https' or parsed.hostname not in HOSTS:
        raise ValueError('Procedencia no autorizada')
    path.parent.mkdir(parents=True, exist_ok=True)
    partial = path.with_name(path.name + '.part')
    if partial.exists() or partial.is_symlink():
        raise ValueError('Transferencia parcial existente; revisar antes de reintentar')
    opener = urllib.request.build_opener(ExactRedirect())
    try:
        with opener.open(urllib.request.Request(url, headers={
                'User-Agent': 'XPR-original-receipt/1.0'}), timeout=timeout) as response, partial.open('xb') as output:
            cap = entry.get('size') or UNKNOWN_SIZE_LIMIT
            size = 0
            for block in iter(lambda: response.read(1024 * 1024), b''):
                size += len(block)
                if size > cap:
                    raise ValueError('Límite de transferencia excedido')
                output.write(block)
        result = verify_original(partial, entry)
        if path.exists():
            raise ValueError('Destino ya existente')
        partial.rename(path)
        return result
    except BaseException:
        # No confundir bytes parciales con un original recibido.
        if partial.is_file() and not partial.is_symlink():
            partial.unlink()
        raise


def package(root, plan_path, receipt_path, received, output):
    if output.exists() or output.is_symlink():
        raise ValueError('No se sobrescribe un expediente anterior')
    output.parent.mkdir(parents=True, exist_ok=True)
    sources = [('priority-originals.json', plan_path),
               ('receipt.json', receipt_path)]
    for item in received:
        path = safe_path(root, item['file'])
        if sha(path) != item['sha256']:
            raise ValueError('Original alterado antes de empaquetar')
        sources.append(('payload/' + item['file'], path))
    sums = ''.join(f'{sha(p)}  {n}\n' for n, p in sources)
    with zipfile.ZipFile(output, 'x', compression=zipfile.ZIP_STORED) as archive:
        for name, path in sources:
            archive.write(path, name)
        archive.writestr('checksums.sha256', sums)
    with zipfile.ZipFile(output) as archive:
        if archive.testzip() is not None:
            raise ValueError('CRC de expediente incorrecto')
        if set(archive.namelist()) != {n for n, _ in sources} | {'checksums.sha256'}:
            raise ValueError('Inventario del expediente incorrecto')
        for name, path in sources:
            with archive.open(name) as stream:
                if _hash(stream) != sha(path):
                    raise ValueError('Contenido del expediente incorrecto')
    return sha(output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--workspace', type=Path, default=Path('xpr-docs-receipt'))
    parser.add_argument('--timeout', type=int, default=60)
    parser.add_argument('--verify-only', action='store_true')
    args = parser.parse_args()
    plan_path = Path(__file__).resolve().with_name('priority-originals.json')
    if sha(plan_path) != PLAN_SHA256:
        parser.error('Identidad del inventario derivado incorrecta')
    plan = json.loads(plan_path.read_text(encoding='utf-8'))
    entries = plan['entries']
    if len(entries) != 30 or len({e['file'] for e in entries}) != 30:
        parser.error('Población inesperada')
    root = args.workspace.resolve()
    payload = root / 'payload'
    root.mkdir(parents=True, exist_ok=True)
    results = []
    failed_hosts = set()
    for entry in entries:
        record = {'file': entry['file'], 'url': entry['url'],
                  'expected_sha256': entry['hashes']['sha256'],
                  'expected_size': entry.get('size')}
        host = urlparse(entry['url']).hostname
        try:
            path = safe_path(payload, entry['file'])
            if path.exists():
                details = verify_original(path, entry)
                record.update(details, state='verified_existing')
            elif args.verify_only:
                record.update(state='missing_verify_only')
            elif host in failed_hosts:
                record.update(state='blocked_host_dns_not_attempted')
            else:
                details = download(entry, path, args.timeout)
                record.update(details, state='received_verified')
        except Exception as error:
            # No repetir solicitudes de una procedencia con DNS no disponible.
            import socket
            if isinstance(getattr(error, 'reason', None), socket.gaierror):
                failed_hosts.add(host)
            record.update(state='not_verified', error_type=type(error).__name__, error=str(error))
        results.append(record)
        print(record['state'], record['file'], flush=True)
    accepted = [r for r in results if r['state'] in ('verified_existing', 'received_verified')]
    receipt = {'control': plan['control'], 'inventory_sha256': plan['inventory_sha256'],
               'plan_sha256': PLAN_SHA256, 'coordinator_disposition_sha256': plan['coordinator_disposition_sha256'],
               'expected_count': len(entries), 'verified_count': len(accepted),
               'state': 'complete' if len(accepted) == len(entries) else 'partial',
               'installation': False, 'activation': False, 'results': results}
    receipt_path = root / 'receipt.json'
    tmp = root / 'receipt.json.tmp'
    tmp.write_text(json.dumps(receipt, indent=2, ensure_ascii=False) + '\n', encoding='utf-8')
    tmp.replace(receipt_path)
    if accepted:
        name = f'xpr-x02-docs-originals-{len(accepted):02d}-of-30.zip'
        output = root / name
        i = 1
        while output.exists():
            output = root / f'{name[:-4]}-{i:03d}.zip'
            i += 1
        digest = package(payload, plan_path, receipt_path, accepted, output)
        output.with_name(output.name + '.sha256').write_text(f'{digest}  {output.name}\n', encoding='utf-8')
        print('Expediente:', output, '\nSHA-256:', digest)
    print(f'Originales verificados: {len(accepted)}/30')
    return 0 if len(accepted) == 30 else 2


if __name__ == '__main__':
    sys.exit(main())

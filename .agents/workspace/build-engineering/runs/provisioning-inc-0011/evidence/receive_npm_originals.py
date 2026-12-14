"""Recibe los dos archivos exactos de coord-0024 sin instalar ni activar."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import tarfile

RECEIPT = '3226f4274c41777632dd83db80500984eaa54189c9384d82811865add3192b0f'
ARCHIVES = (
    (214, '950e8ab214f0ad5860ba1ddb25de85dae110fb0ce4395d1e8041b52f16a143c8'),
    (34, 'c5a91ee265de39a2a225d41fd86fe052c7d374d252fe3992bfece1e305ad3a2d'),
)


def digest(data, algorithm='sha256'):
    return hashlib.new(algorithm, data).hexdigest()


def receive(receipt, archive214, archive34, dest):
    raw = receipt.read_bytes()
    if digest(raw) != RECEIPT:
        raise ValueError('Recibo no adjudicado')
    rows = json.loads(raw)['packages']
    index = {row['payload_path']: row for row in rows}
    if len(rows) != len(index) or len(index) != 248:
        raise ValueError('Población distinta')
    dest = dest.absolute()
    if any(p.is_symlink() for p in (dest, *dest.parents)) or dest.exists():
        raise ValueError('Destino nuevo y directo requerido')
    dest.mkdir(mode=0o700, parents=True)
    seen = set()
    for archive, (count, expected) in zip((archive214, archive34), ARCHIVES):
        if digest(archive.read_bytes()) != expected:
            raise ValueError('Expediente no adjudicado: ' + str(archive))
        with tarfile.open(archive) as tar:
            members = tar.getmembers()
            if len(members) != count:
                raise ValueError('Población de expediente distinta')
            for member in members:
                name = member.name
                if (not member.isfile() or name not in index or name in seen
                        or not re.fullmatch(r'npm/[a-f0-9]{24}/[^/\\]+\.tgz', name)):
                    raise ValueError('Miembro no autorizado: ' + name)
                row = index[name]
                data = tar.extractfile(member).read()
                if (digest(data, 'sha512') != row['sha512'] or
                        digest(data) != row['observed_sha256']):
                    raise ValueError('Original incorrecto: ' + name)
                target = dest / name
                target.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
                with target.open('xb') as stream:
                    stream.write(data)
                target.chmod(0o600)
                seen.add(name)
    if seen != set(index):
        raise ValueError('Unión incompleta')
    return {'verified': len(seen), 'new_acquisitions': 0,
            'receipt_sha256': RECEIPT, 'archives': [a[1] for a in ARCHIVES],
            'custody': 'received_verified_bytes_only', 'activation': 'not_executed'}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('receipt', 'archive214', 'archive34', 'destination'):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    print(json.dumps(receive(args.receipt, args.archive214, args.archive34,
                             args.destination), indent=2))

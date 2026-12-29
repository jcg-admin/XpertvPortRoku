"""Empaqueta fuentes admitidas y verifica sus propios resultados."""
import argparse
import hashlib
from io import BytesIO
import json
from pathlib import Path
import zipfile

from roku_channel_root import development_channel

ROOT = Path(__file__).resolve().parents[2]
CHANNEL = ROOT / "xupertv-roku"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def members(root):
    notice = root / "NOTICE.txt"
    if notice.exists() or notice.is_symlink():
        if notice.is_symlink() or not notice.is_file():
            raise ValueError("Unsafe NOTICE.txt member")
        yield notice.name, notice.read_bytes()
    for name in ("manifest", "components", "images", "rsc", "source"):
        base = root / name
        if base.is_symlink():
            raise ValueError(name)
        paths = [base] if name == "manifest" else sorted(base.rglob("*"))
        if not paths:
            raise ValueError(name)
        for path in paths:
            if path.is_symlink():
                raise ValueError(path)
            if not path.is_dir():
                yield path.relative_to(root).as_posix(), path.read_bytes()


def build(root, target):
    # El orden y las fechas se normalizan para aislar cambios de contenido.
    with zipfile.ZipFile(target, "x") as archive:
        for name, data in members(root):
            archive.writestr(zipfile.ZipInfo(name), data, zipfile.ZIP_DEFLATED, 6)


def write_canonical_members(archive, entries):
    """Escribe miembros ordenados con metadatos fijos en un ZIP ya abierto."""
    for name, data in sorted(entries):
        item = zipfile.ZipInfo(name, (1980, 1, 1, 0, 0, 0))
        item.create_system = 3
        item.external_attr = 0o100644 << 16
        archive.writestr(item, data)


def build_canonical(root, target):
    """Empaqueta miembros ordenados sin variaciones de zlib o plataforma."""
    with zipfile.ZipFile(target, "x", compression=zipfile.ZIP_STORED) as archive:
        write_canonical_members(archive, members(root))

def inventory(path):
    entries = {}
    with zipfile.ZipFile(path) as archive:
        for item in archive.infolist():
            if item.filename in entries:
                raise ValueError(f"Entrada duplicada: {item.filename}")
            data = archive.read(item)  # También valida CRC.
            entries[item.filename] = (item.file_size, digest(data))
    return entries


def source_inventory(root):
    """Identifica entradas autorizables sin construir bytes de distribución."""
    entries = {name: (len(data), digest(data)) for name, data in members(root)}
    return dict(files=len(entries), members=entries, package_generated=False)


def verify_current(root):
    """Verifica dos ZIP en memoria contra el inventario propio de fuentes."""
    expected = {name: (len(data), digest(data)) for name, data in members(root)}
    first = BytesIO()
    second = BytesIO()
    build(root, first)
    build(root, second)
    if inventory(first) != expected or inventory(second) != expected:
        raise ValueError("Contenido empaquetado distinto de las fuentes")
    payload = first.getvalue()
    if payload != second.getvalue():
        raise ValueError("Empaquetado no reproducible")
    return dict(bytes=len(payload), sha256=digest(payload), files=len(expected),
                reproducible=True, members=expected)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=("plan",))
    parser.parse_args()
    with development_channel(ROOT, CHANNEL) as channel:
        print(json.dumps(source_inventory(channel), sort_keys=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

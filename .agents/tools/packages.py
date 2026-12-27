"""Empaqueta fuentes admitidas y verifica sus propios resultados."""
import argparse
import hashlib
from io import BytesIO
import json
from pathlib import Path
import zipfile

ROOT = Path(__file__).resolve().parents[2]
CHANNEL = ROOT / "xupertv-roku"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def members(root):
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


def inventory(path):
    entries = {}
    with zipfile.ZipFile(path) as archive:
        for item in archive.infolist():
            if item.filename in entries:
                raise ValueError(f"Entrada duplicada: {item.filename}")
            data = archive.read(item)  # También valida CRC.
            entries[item.filename] = (item.file_size, digest(data))
    return entries


def summary(path, entries):
    return dict(bytes=path.stat().st_size, sha256=digest(path.read_bytes()),
                files=sum(not name.endswith("/") for name in entries),
                directories=sorted(n for n in entries if n.endswith("/")))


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
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("build").add_argument("target", type=Path)
    commands.add_parser("check")
    args = parser.parse_args()
    if args.command == "check":
        print(json.dumps(verify_current(CHANNEL), sort_keys=True))
    else:
        if args.target.resolve().is_relative_to(ROOT):
            parser.error("Usa una ruta temporal fuera del repositorio.")
        build(CHANNEL, args.target)
        print(json.dumps(summary(args.target, inventory(args.target)), sort_keys=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

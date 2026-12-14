"""Construcción temporal, comparación de ZIP y prueba aislada del publicador."""
import argparse
import ast
import hashlib
import json
import os
from pathlib import Path
import shutil
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[2]
CHANNEL = ROOT / "XuperTV Roku vmanguangua fixed"
REFERENCES = ("XuperTV-v3-fixed.zip", "XuperTV-vManguangua-fixed.zip")
PUBLISHER_HASH = "9d785911d13dd157c80e7cb075b3c2ef018a944137b96ec77c80f73b11dcda7c"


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
                raise ValueError(f"Entrada duplicada en {path.name}: {item.filename}")
            data = archive.read(item)  # También valida CRC.
            entries[item.filename] = (item.file_size, digest(data))
    return entries


def summary(path, entries):
    return dict(bytes=path.stat().st_size, sha256=digest(path.read_bytes()),
                files=sum(not name.endswith("/") for name in entries),
                directories=sorted(n for n in entries if n.endswith("/")))


def compare(target):
    candidate = inventory(target)
    report = {"candidate": summary(target, candidate), "references": {}}
    for name in REFERENCES:
        path = ROOT / name
        original = inventory(path)
        changes = {key: {"candidate": candidate.get(key), "reference": original.get(key)}
                   for key in sorted(candidate.keys() | original.keys())
                   if candidate.get(key) != original.get(key)}
        report["references"][name] = dict(summary(path, original), differences=changes)
    print(json.dumps(report, indent=2, sort_keys=True))
    # v3 es una referencia histórica. La edición Manguangua debe coincidir.
    return int(bool(report["references"][REFERENCES[1]]["differences"]))


def auxiliary():
    publisher = CHANNEL / "installer/publicar_ota.py"
    code = publisher.read_bytes()
    if digest(code) != PUBLISHER_HASH:
        raise ValueError("Revisar el bloque de empaquetado antes de actualizar la huella.")
    # Ejecutar sólo las instrucciones revisadas de build_all, sin importar el módulo.
    function = next(n for n in ast.parse(code).body
                    if isinstance(n, ast.FunctionDef) and n.name == "build_all")
    block = ast.Module(body=[n for n in function.body if n.end_lineno <= 67],
                       type_ignores=[])
    with tempfile.TemporaryDirectory() as directory:
        root = Path(directory)
        expected = {"manifest", "source/main.brs", "components/tasks/test.xml",
                    "images/icon.png", "rsc/empty.dat"}
        for name in expected | {"installer/test.cs", "excluded.txt"}:
            path = root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(b"" if name.endswith(".dat") else name.encode())
        exec(compile(block, str(publisher), "exec"),
             dict(ROOT=directory, os=os, zipfile=zipfile, shutil=shutil))
        replica = root / "candidate.zip"
        build(root, replica)
        fixture = {name: (root / name).read_bytes() for name in expected}
        for path in [replica, *(root / name for name in REFERENCES)]:
            with zipfile.ZipFile(path) as archive:
                if (len(archive.infolist()) != len(expected) or
                        {n: archive.read(n) for n in archive.namelist()} != fixture):
                    raise ValueError(path.name)
        if (root / REFERENCES[0]).read_bytes() != (root / REFERENCES[1]).read_bytes():
            raise ValueError("La copia del publicador difiere del ZIP inicial.")
        print("OK publicar_ota.py L49–67", PUBLISHER_HASH,
              "5 entradas, 2 exclusiones, 2 ZIP idénticos y réplica equivalente")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    for action in ("build", "compare"):
        commands.add_parser(action).add_argument("target", type=Path)
    commands.add_parser("auxiliary")
    args = parser.parse_args()
    if args.command == "auxiliary":
        auxiliary()
    elif args.command == "compare":
        return compare(args.target)
    else:
        if args.target.resolve().is_relative_to(ROOT):
            parser.error("Usa una ruta temporal fuera del repositorio.")
        build(CHANNEL, args.target)
        print(json.dumps(summary(args.target, inventory(args.target)), sort_keys=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

"""Pruebas de rechazo sobre copias desechables del candidato."""
import shutil
import sys
import tempfile
from pathlib import Path

import candidates as c


def check(folder):
    record = c.validate(folder)
    for name in sorted(p.name for p in folder.iterdir()) + ["extra"]:
        with tempfile.TemporaryDirectory() as tmp:
            copy = Path(tmp) / "copy"
            shutil.copytree(folder, copy)
            with (copy / name).open("ab") as stream:
                stream.write(b"x")
            try:
                c.validate(copy)
            except ValueError as exc:
                print(name, str(exc))
            else:
                raise AssertionError(name)
    try:
        c.inspect_pe(folder / "Installer.exe", record["profile"]["version"], b"otro canal")
    except ValueError as exc:
        if "no contiene" not in str(exc):
            raise
        print("recurso", str(exc))
    else:
        raise AssertionError("Aceptó un recurso diferente")


if __name__ == "__main__":
    check(Path(sys.argv[1]))

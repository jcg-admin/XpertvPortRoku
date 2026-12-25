"""Audita los archivos versionados de doc y sus referencias literales."""

import argparse
from collections import Counter
import hashlib
import json
import posixpath
from pathlib import Path, PurePosixPath
import re
import subprocess
from zipfile import ZipFile


def git(root, *args):
    """Consulta el corte fuente, sin leer registros privados del entorno."""
    return subprocess.check_output(["git", "-C", str(root), *args])


def escaped(value):
    """Omite etiquetas Sphinx del tipo nombre visible <ruta>."""
    found = re.search(r"<([^<>]+)>$", value)
    return found[1].strip() if found else value.strip()


def records(root):
    """Proyecta bytes, parseos y brechas de referencias por archivo."""
    revision = git(root, "rev-parse", "HEAD").decode().strip()
    paths = git(root, "ls-files", "-z", "--", "doc").decode().strip("\0").split("\0")
    entries, findings = [], []
    for name in sorted(paths):
        path = root / name
        raw = path.read_bytes()
        frozen = git(root, "show", f"{revision}:{name}")
        if raw != frozen:
            raise ValueError(f"Doc does not match the audited commit: {name}")
        kind = path.suffix or "(no suffix)"
        entries.append({"path": name, "sha256": hashlib.sha256(raw).hexdigest(),
                        "bytes": len(raw), "kind": kind})
        if kind == ".json":
            json.loads(raw)
        elif kind == ".xlsx":
            with ZipFile(path) as archive:
                if archive.testzip():
                    raise ValueError(f"Invalid OOXML archive: {name}")
        elif kind == ".rst":
            for index, line in enumerate(raw.decode().splitlines(), 1):
                refs = [("doc", escaped(r)) for r in re.findall(r":doc:`([^`]+)`", line)]
                match = re.match(r"^\s*\.\.\s+(literalinclude|include)::\s+([^\s]+)", line)
                if match:
                    refs.append((match[1], match[2]))
                for role, argument in refs:
                    if argument.startswith(("http://", "https://", "#", "<")):
                        continue
                    if argument.startswith("/"):
                        dest = "doc/" + argument.lstrip("/")
                    else:
                        dest = (PurePosixPath(name).parent / argument).as_posix()
                    dest = posixpath.normpath(dest)
                    if role == "doc" and not any(dest.endswith(v) for v in (".rst", ".md")):
                        options = (dest + ".rst", dest + ".md", dest + "/index.rst")
                    else:
                        options = (dest,)
                    if not any((root / option).is_file() for option in options):
                        findings.append({"path": name, "line": index, "role": role,
                                         "literal": argument, "expected": list(options)})
    return {"head": revision, "paths": len(entries), "file_types": dict(Counter(r["kind"] for r in entries)),
            "unresolved_literal_references": findings, "inventory": entries,
            "boundary": "Structural and literal-reference audit; no native render or blanket semantic approval."}


def main():
    """Genera el expediente de auditoría reproducible desde HEAD."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.write_text(json.dumps(records(args.root.resolve()), indent=2,
                                      ensure_ascii=False) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()

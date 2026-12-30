"""Audita los archivos versionados de doc y sus referencias literales."""

import argparse
from collections import Counter
import hashlib
import json
import posixpath
from pathlib import Path, PurePosixPath
import re
import subprocess
from urllib.parse import unquote, urlsplit
from zipfile import ZipFile


def git(root, *args):
    """Consulta el corte fuente, sin leer registros privados del entorno."""
    return subprocess.check_output(["git", "-C", str(root), *args])


def escaped(value):
    """Omite etiquetas Sphinx del tipo nombre visible <ruta>."""
    found = re.search(r"<([^<>]+)>$", value)
    return found[1].strip() if found else value.strip()


def document_link_findings(source, text, documents):
    """Comprueba destinos explícitos; las anclas implícitas requieren Sphinx."""
    findings = []
    is_markdown = source.endswith(".md")
    expression = (
        r"\[[^\]\n]+\]\(([^)\n]+)\)"
        if is_markdown else r"(?<!`)\`[^`<>]+<([^<>]+)>\s*`_"
    )
    fenced = False
    literal_indent = None
    for number, line in enumerate(text.splitlines(), 1):
        stripped = line.strip()
        indent = len(line) - len(line.lstrip())
        if is_markdown and stripped.startswith(("```", "~~~")):
            fenced = not fenced
            continue
        if fenced:
            continue
        if literal_indent is not None:
            if not stripped or indent > literal_indent:
                continue
            literal_indent = None
        if not is_markdown and stripped.endswith("::"):
            literal_indent = indent
            continue
        if not is_markdown and re.match(r"\.\.\s+(?:code-block|sourcecode|code|literalinclude)::", stripped):
            literal_indent = indent
            continue
        # Una ruta en un literal no equivale a una referencia navegable.
        if is_markdown:
            code_spans = [span.span() for span in re.finditer(r"`[^`]*`", line)]
        else:
            code_spans = [span.span() for span in re.finditer(r"``[^`]*``", line)]
        for match in re.finditer(expression, line):
            if any(start <= match.start() < end for start, end in code_spans):
                continue
            literal = match[1].strip()
            parts = urlsplit(literal)
            if parts.scheme or parts.netloc:
                continue
            destination = unquote(parts.path)
            if not destination.endswith((".rst", ".md")):
                continue
            target = posixpath.normpath(
                (PurePosixPath(source).parent / destination).as_posix()
            )
            reason = None
            if target not in documents or destination.startswith("/"):
                reason = "missing_destination"
            elif parts.fragment:
                label = unquote(parts.fragment)
                anchors = (
                    re.findall(r"""^\s*<a\s+id=["']([^"']+)["']""", documents[target], re.M)
                    if target.endswith(".md")
                    else re.findall(r"^\s*\.\.\s+_([^:]+):\s*$", documents[target], re.M)
                )
                if label not in anchors:
                    reason = "unverified_anchor"
            if reason:
                findings.append({
                    "path": source, "line": number, "literal": literal,
                    "expected": target, "reason": reason,
                })
    return findings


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
    # Inventario de navegación editorial: no altera la auditoría histórica.
    names = git(root, "ls-files", "-z").decode().strip("\0").split("\0")
    documents = {
        name: (root / name).read_text(encoding="utf-8")
        for name in names
        if Path(name).suffix in (".rst", ".md")
    }
    link_findings = []
    for name, content in documents.items():
        if name.startswith((".agents/workspace/", "doc/project-management/registers/",
                            "research/")):
            continue
        link_findings.extend(document_link_findings(name, content, documents))
    return {"head": revision, "paths": len(entries), "file_types": dict(Counter(r["kind"] for r in entries)),
            "unresolved_literal_references": findings, "inventory": entries,
            "explicit_document_link_findings": link_findings,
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

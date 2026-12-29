"""Índice léxico de la aplicación. No guarda cuerpos ni valores de configuración."""
import argparse
import ast
import json
import hashlib
import re
from collections import Counter, defaultdict
from pathlib import Path
from xml.etree import ElementTree

from roku_channel_root import development_channel

ROOT = Path(__file__).resolve().parents[2]
APP = ROOT / "xupertv-roku"


def inventory():
    with development_channel(ROOT, APP) as channel:
        return inventory_channel(channel)


def inventory_channel(channel):
    rows = set()
    definitions = defaultdict(set)
    references = []
    bodies = defaultdict(list)
    scopes = defaultdict(set)

    def record(kind, target, origin="", number=0):
        rows.add((path, number, origin, kind, target))

    files = {p.relative_to(channel).as_posix(): p for p in channel.rglob("*") if p.is_file()}
    for path, file in sorted(files.items()):
        ext = file.suffix
        record("file", ext or "manifest")
        if path.startswith("source/") and ext == ".brs":
            scopes[path].add("main")
        if ext == ".xml":
            scopes[path].add(path)
            root = ElementTree.parse(file).getroot()
            name = root.get("name")
            record("component", root.get("extends"), name)
            for node in root.iter():
                if node.tag == "script":
                    script = node.get("uri").removeprefix("pkg:/")
                    scopes[script].add(path)
                    record("imports" if script in files else "missing", script, name)
                elif node.tag == "field":
                    key = name + "." + node.get("id")
                    record("field", node.get("type", "alias"), key)
                    if node.get("onChange"):
                        references.append((path, 0, key, "callback", node.get("onChange")))
                elif node.tag == "function":
                    references.append((path, 0, name, "interface", node.get("name")))
                elif node.get("id"):
                    record("node", node.tag, name + "." + node.get("id"))
            continue
        if path == "manifest":
            for line in file.read_text().splitlines():
                if "=" in line:
                    record("config", line.split("=")[0])
            continue
        if ext == ".py":
            tree = ast.parse(file.read_text())
            for statement in tree.body:
                if isinstance(statement, ast.If) and "__name__" in ast.unparse(statement.test):
                    record("entry", "__main__", "", statement.lineno)
                    for call in ast.walk(statement):
                        if isinstance(call, ast.Call) and isinstance(call.func, ast.Name):
                            references.append((path, call.lineno, "__main__", "call", call.func.id))
            for f in ast.walk(tree):
                if isinstance(f, ast.Assign) and isinstance(f.targets[0], ast.Name) and f.col_offset == 0:
                    record("module", f.targets[0].id, "", f.lineno)
                if isinstance(f, ast.FunctionDef):
                    record("routine", f.name, "", f.lineno)
                    definitions[ext, f.name].add(path + ":" + str(f.lineno))
                    for call in ast.walk(f):
                        if isinstance(call, ast.Call) and isinstance(call.func, ast.Name):
                            references.append((path, call.lineno, f.name, "call", call.func.id))
            continue
        if ext not in (".brs", ".cs"):
            record("resource", file.name)
            continue
        brs = ext == ".brs"
        current = ""
        block = []
        for n, raw in enumerate(file.read_text(encoding="utf-8-sig").splitlines(), 1):
            if brs:
                # Los apóstrofos dentro de literales no inician comentarios.
                raw = re.sub(r"(?P<literal>\"(?:[^\"]|\"\")*\")|'.*$",
                             lambda match: match["literal"] or "", raw)
            line = re.sub(r'"(?:[^"]|"")*"', '""', raw).split("//")[0]
            if not line.strip():
                continue
            if not brs:
                for kind, pattern in [
                    ("class", r"\bclass\s+(\w+)"), ("assembly-use", r"^using ([\w.]+);"),
                    ("constant", r"\bconst\s+\w+\s+(\w+)"),
                    ("member", r"^        (?:private|public) (?:static )?(?:readonly )?[\w<>.\[\]]+ (\w+)\s*[;=]"),
                    ("event", r"\.(\w+)\s*\+=")]:
                    for token in re.findall(pattern, line):
                        record(kind, token, "", n)
            declaration = re.match(r"\s*(?:sub|function)\s+(\w+)\s*\(" if brs else
                                   r"\s*(?:public|private|protected|internal)\s+(?:[\w<>,.\[\]]+\s+)*(\w+)\s*\(", line, re.I)
            if declaration:
                current = declaration[1]
                block = []
                record("routine", current, "", n)
                definitions[ext, current.lower() if brs else current].add(path + ":" + str(n))
                if current.lower() in ("main", "init", "onkeyevent"):
                    record("entry", current, "", n)
                if not brs or ":" not in line:
                    continue
                # Las declaraciones de una línea pueden contener llamadas.
                line = line.split(":", 1)[1]
            if brs and re.match(r"\s*end\s+(sub|function)\b", line, re.I):
                if len(block) >= 3:
                    bodies[hashlib.sha256("\n".join(block).encode()).hexdigest()].append((path, n, current))
                current = ""
                continue
            if not current:
                continue
            block.append(raw.strip())
            for name in re.findall(r"(?<![.\w])(\w+)\s*\(", line):
                if name.lower() not in ("if", "for", "while", "return", "using", "catch", "and", "or", "not", "switch"):
                    references.append((path, n, current, "call", name))
            if not brs:
                for field, cb in re.findall(r"\.(\w+)\s*\+=\s*(\w+)\s*;", line):
                    references.append((path, n, current + "." + field, "callback", cb))
                for target in re.findall(r"new Thread\((\w+)\)", line):
                    references.append((path, n, current, "worker", target))
                continue
            for timer in re.findall(r'(\w+)\s*=\s*CreateObject\("roSGNode",\s*"Timer"\)', raw, re.I):
                record("timer", timer, current, n)
            for field in re.findall(r"\bm\.(\w+(?:\.\w+)?)", line, re.I):
                record("state", field.lower(), current, n)
            for event, callback in re.findall(r'\.ObserveField(?:Scoped)?\s*\(\s*"(\w+)"\s*,\s*"(\w+)"', raw, re.I):
                references.append((path, n, current + "." + event, "callback", callback))
            for cb in re.findall(r'\.functionName\s*=\s*"(\w+)"', raw, re.I):
                references.append((path, n, current, "task", cb))
            for resource in re.findall(r'CreateObject\(\s*"(\w+)"', raw, re.I):
                record("create", resource, current, n)
            for component in re.findall(r'(?:CreateObject\(\s*"roSGNode",\s*|CreateScene\()"([\w]+)"', raw, re.I):
                record("instantiate", component, current, n)

    incoming = set()
    for path, n, origin, kind, name in references:
        ext = Path(path).suffix
        ext = ".brs" if ext == ".xml" else ext
        targets = definitions.get((ext, name.lower() if ext == ".brs" else name), ())
        if ext == ".brs":
            targets = {t for t in targets if scopes[path] & scopes[t.rsplit(":", 1)[0]]}
        else:
            # El puente y el instalador se compilan por separado.
            targets = {t for t in targets if t.rsplit(":", 1)[0] == path}
        incoming.update(targets)
        if not targets:
            record("external-or-unknown" if kind == "call" else "missing-" + kind, name, origin, n)
        for target in targets:
            record(kind, name + "@" + target, origin, n)
    for path, n, origin, kind, name in list(rows):
        if kind == "routine" and path + ":" + str(n) not in incoming and name.lower() not in ("main", "init", "onkeyevent"):
            record("no-static-caller", name, "", n)
    for digest, group in bodies.items():
        if len(group) > 1:
            for path, n, origin in group:
                record("duplicate", digest[:16], origin, n)
    return sorted(rows)


if __name__ == "__main__":
    import sys
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Verificar la captura versionada")
    parser.add_argument("--metrics", action="store_true", help="Emitir JSON en lugar del TSV")
    parser.add_argument("--snapshot", type=Path,
                        help="Captura alternativa; requiere --check")
    args = parser.parse_args()
    if args.snapshot is not None and not args.check:
        parser.error("--snapshot requires --check")
    rows = inventory()
    totals = Counter(r[3] for r in rows)
    table = "archivo\tlínea\torigen\trelación\tdestino\n" + "".join(
        "\t".join(map(str, row)) + "\n" for row in rows)
    if args.check:
        snapshot = args.snapshot or ROOT / "research/runs/structure.tsv"
        if table != snapshot.read_text(encoding="utf-8"):
            sys.exit("El inventario versionado difiere de la aplicación")
        if any(kind.startswith("missing") for kind in totals):
            sys.exit("Hay referencias a scripts o eventos sin resolver")
    if args.metrics:
        groups = Counter(Path(p).suffix for p, _, _, k, _ in rows if k == "routine")
        print(json.dumps({"relations": totals, "routines": groups}, indent=2, sort_keys=True))
        sys.exit(0)
    if not args.check:
        sys.stdout.write(table)
    print(dict(sorted(totals.items())), file=sys.stderr)

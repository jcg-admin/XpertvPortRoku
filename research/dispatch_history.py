"""Rastrea los 29 casos a través de blobs únicos y del inventario actual."""
from collections import defaultdict
import re
import subprocess

from reach import APP, ROOT, dispatch

REV = "1d46b107e8f56407f8f8ebdc862860963d17285e"


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT).decode("utf-8-sig")


def main():
    previous = [row.split("\t") for row in git("show", REV + ":research/runs/reach.tsv").splitlines()[1:]]
    table = [row.split("\t") for row in git("show", REV + ":research/runs/structure.tsv").splitlines()[1:]]
    known = {(p, n): int(line) for p, line, _, kind, n in table if kind == "no-static-caller"}
    if len(known) != 29 or set(known) != {(p, n) for p, _, n, *_ in previous}:
        raise AssertionError("Cambió la población")
    history = defaultdict(set)
    for revision in git("rev-list", REV).splitlines():
        for entry in git("ls-tree", "-r", revision, "--", APP).splitlines():
            meta, path = entry.split("\t", 1)
            if path.endswith((".brs", ".xml", ".cs", ".py")):
                history[path.removeprefix(APP)].add(meta.split()[-1])
    sources = {blob: git("cat-file", "blob", blob) for blobs in history.values() for blob in blobs}
    print("archivo", "línea", "nombre", "blobs adicionales", "ruta de entrada posible", "disposición", sep="\t")
    for path, name in sorted(known):
        suffix = (".brs", ".xml") if path.endswith(".brs") else (path[path.rindex("."):],)
        pattern = re.compile(r"\b" + re.escape(name) + r"\b", re.I if len(suffix) == 2 else 0)
        mentions = {b for p, blobs in history.items() if p.endswith(suffix) for b in blobs
                    if len(pattern.findall(sources[b])) > int(p == path)}
        if name == "ToString":
            dispatch(git("show", REV + ":" + APP + path))
            route = "virtual confirmado"
        elif name == "Q":
            route = "literal de diagnóstico"
        elif name.startswith("On"):
            route = "callback sin registro literal"
        elif name.startswith(("THEME_", "RAIL_", "Brand_")):
            route = "configuración sin consumidor literal"
        elif path.endswith(".py"):
            route = "importación externa sin acreditar"
        elif path.startswith("components/"):
            route = "escena sin entrada XML identificada"
        else:
            route = "biblioteca sin invocación estática"
        print(path, known[path, name], name, len(mentions), route,
              "INTEGRATED" if name == "ToString" else "DEFERRED", sep="\t")


if __name__ == "__main__":
    main()

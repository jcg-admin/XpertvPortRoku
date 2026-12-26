"""Proyecta nombres de componentes sin modificar las etapas históricas."""
import json
from pathlib import Path
import re

NAMES = json.loads(
    (Path(__file__).resolve().parent / "semantic/component_names.json").read_bytes()
)
FILES = NAMES["files"]
TYPES = NAMES["types"]
SOURCE_FILES = json.loads(
    (Path(__file__).resolve().parent / "semantic/source_names.json").read_bytes()
)


def project(files):
    """Aplica el contrato de nombres al árbol reconstruido, después de sus parches."""
    if set(FILES.values()) & files.keys():
        raise ValueError("Component rename requires the unmodified source stage")
    return {FILES.get(name, name): rewrite(name, data) for name, data in files.items()}


def rewrite(name, data):
    if not name.endswith((".brs", ".xml")):
        return data
    for old, new in FILES.items():
        data = data.replace(f'pkg:/{old}"'.encode(), f'pkg:/{new}"'.encode())
    for old, new in TYPES.items():
        source, destination = old.encode(), new.encode()
        data = re.sub(rb'((?:\bname=|\bfunctionName\s*=\s*|\broSGNode",\s*)")'
                      + source + rb'"', lambda m: m[1] + destination + b'"', data)
    return data.replace(b"sub XuperTask()", b"sub PortalRequestTask()")


def alternatives(aliases, path):
    """Enumera todos los nombres explícitos de una ruta, sin buscar por basename."""
    edges = (*aliases.items(), *FILES.items(), *SOURCE_FILES.items())
    group = {path}
    while True:
        neighbors = {candidate for left, right in edges if left in group or right in group
                     for candidate in (left, right)}
        if neighbors <= group:
            return group
        group.update(neighbors)

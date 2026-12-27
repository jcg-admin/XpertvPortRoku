"""Verifica renombres de scripts y referencias pkg en árboles fuente locales."""
import argparse
from pathlib import Path, PurePosixPath
import re
import xml.etree.ElementTree as ET

TASK_MOVES = {
    "components/Tasks/68d2f.brs": "components/Tasks/manifest_proxy.brs",
    "components/Tasks/9c751.brs": "components/Tasks/portal_request_task.brs",
    "components/Tasks/7be14.brs": "components/Tasks/vod_probe_task.brs",
    "components/Tasks/8f036.brs": "components/Tasks/subtitle_task.brs",
}
REFERENCE = re.compile(rb'pkg:/([A-Za-z0-9_.\-/]+\.[A-Za-z0-9]+)')


def path_valid(name):
    path = PurePosixPath(name)
    return bool(name) and path.as_posix() == name and not path.is_absolute() and all(
        part not in (".", "..") and not part.startswith(".") for part in path.parts)


def check_references(files):
    folded = {key.casefold() for key in files}
    if len(folded) != len(files) or not all(path_valid(name) for name in files):
        raise ValueError("invalid_posix_inventory")
    for name, payload in files.items():
        if name.endswith(".xml"):
            root = ET.fromstring(payload)
            for child in root.iter("script"):
                uri = child.get("uri", "")
                if not uri.startswith("pkg:/") or uri.removeprefix("pkg:/") not in files:
                    raise ValueError("missing_xml_script")
                if not uri.endswith((".brs", ".bs")):
                    raise ValueError("invalid_xml_script_type")
        if name == "manifest" or name.endswith((".brs", ".bs", ".xml")):
            for match in REFERENCE.findall(payload):
                if match.decode("ascii") not in files:
                    raise ValueError("missing_pkg_reference")


def migrated(files, mapping):
    """Devuelve la proyección exacta, sin editar el árbol de entrada."""
    if (not all(path_valid(name) and name.endswith(".brs") for name in (*mapping, *mapping.values()))
            or not set(mapping) <= files.keys() or set(mapping.values()) & files.keys()
            or len(set(mapping.values())) != len(mapping)):
        raise ValueError("invalid_rename_mapping")
    result = {}
    for name, contents in files.items():
        if name == "manifest" or name.endswith((".brs", ".xml")):
            def move(match):
                original = match[1].decode("ascii")
                return b"pkg:/" + mapping.get(original, original).encode("ascii")
            contents = REFERENCE.sub(move, contents)
        result[mapping.get(name, name)] = contents
    return result


def verify(before, after, mapping=TASK_MOVES):
    expected = migrated(before, mapping)
    check_references(after)
    if expected != after:
        raise ValueError("unrelated_code_or_inventory_delta")


def load_tree(root):
    return {path.relative_to(root).as_posix(): path.read_bytes()
            for path in root.rglob("*") if path.is_file()}


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("before", type=Path)
    cli.add_argument("after", type=Path)
    args = cli.parse_args()
    verify(load_tree(args.before), load_tree(args.after))
    print("PASS semantic route verification: POSIX tree, XML scripts and pkg references")

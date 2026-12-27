"""Verifica las rutas, tipos SceneGraph y entradas de Tasks."""

import argparse
from pathlib import Path, PurePosixPath
import re
import sys
import xml.etree.ElementTree as ET

from component_names import FILES, SOURCE_FILES, TYPES
from verify_semantic_routes import check_references, load_tree

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / ".agents/tools"))
from git_gate import is_pascal_brightscript_filename


def verify(root):
    files = load_tree(root)
    check_references(files)
    stale = (FILES.keys() | SOURCE_FILES.keys()) & files.keys()
    if stale:
        raise ValueError(f"Legacy component paths: {sorted(stale)}")
    if any(not is_pascal_brightscript_filename(PurePosixPath(name).name)
           for name in files if name.lower().endswith((".brs", ".bs"))):
        raise ValueError("Product BrightScript paths must use PascalCase")
    components = {}
    documents = []
    for name, raw in files.items():
        if not name.startswith("components/") or not name.endswith(".xml"):
            continue
        document = ET.fromstring(raw)
        component = document.attrib["name"]
        stem = PurePosixPath(name).stem
        if (stem != component or not is_pascal_brightscript_filename(stem + ".brs")
                or component.casefold() in components or component in TYPES):
            raise ValueError(f"Unpaired or ambiguous component type: {component}")
        components[component.casefold()] = component
        documents.append(document)
        imports = set()
        for item in document.iter("script"):
            uri = item.get("uri")
            if uri is not None and uri in imports:
                raise ValueError(f"Duplicate script URI in {component}: {uri}")
            imports.add(uri)
        siblings = [PurePosixPath(name).with_suffix(ext).as_posix() for ext in (".brs", ".bs")]
        siblings = [script for script in siblings if script in files]
        if len(siblings) > 1:
            raise ValueError(f"Ambiguous sibling scripts: {component}")
        for script in siblings:
            if "pkg:/" + script not in imports:
                raise ValueError(f"Missing sibling script: {component}")
            if document.get("extends") == "Task":
                callback = re.search(rb'\bm\.top\.functionName\s*=\s*"(?P<name>\w+)"', files[script])
                if not callback or not re.search(rb"(?im)^sub\s+" + callback["name"] + rb"\(", files[script]):
                    raise ValueError(f"Task callback does not resolve: {component}")
    for document in documents:
        names = [document.get("extends", "")]
        names.extend(node.tag for node in document.iter())
        for target in names:
            canonical = components.get(target.casefold(), target)
            if canonical != target or target in TYPES:
                raise ValueError(f"Retired or mis-cased SceneGraph type: {target}")
    for name, raw in files.items():
        if name.endswith((".brs", ".bs")):
            for target in re.findall(rb'(?i)createObject\(\s*"roSGNode"\s*,\s*"([A-Za-z_]\w*)"', raw):
                target = target.decode()
                if target in TYPES or (target.casefold() in components and components[target.casefold()] != target):
                    raise ValueError(f"Retired or mis-cased SceneGraph consumer: {name}")
    return len(components)


def main():
    arguments = argparse.ArgumentParser(description=__doc__)
    arguments.add_argument("source", type=Path)
    count = verify(arguments.parse_args().source)
    print(f"PASS {count} SceneGraph components; exact scripts, type references and task callbacks")


if __name__ == "__main__":
    main()

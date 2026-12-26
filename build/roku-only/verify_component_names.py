"""Verifica las rutas, tipos SceneGraph y entradas de Tasks."""

import argparse
from pathlib import Path
import re
import xml.etree.ElementTree as ET

from component_names import FILES, SOURCE_FILES, TYPES
from verify_semantic_routes import check_references, load_tree


def verify(root):
    files = load_tree(root)
    check_references(files)
    stale = (FILES.keys() | SOURCE_FILES.keys()) & files.keys()
    if stale:
        raise ValueError(f"Legacy component paths: {sorted(stale)}")
    if any(not re.fullmatch(r"[A-Z][A-Za-z0-9]*", Path(name).stem)
           for name in files if name.endswith(".brs")):
        raise ValueError("Product BrightScript paths must use PascalCase")
    components = {}
    for name, raw in files.items():
        if not name.startswith("components/") or not name.endswith(".xml"):
            continue
        document = ET.fromstring(raw)
        component = document.attrib["name"]
        if Path(name).stem != component or component.casefold() in components or component in TYPES:
            raise ValueError(f"Unpaired or ambiguous component type: {component}")
        components[component.casefold()] = component
        siblings = {item.get("uri") for item in document.iter("script")}
        script = str(Path(name).with_suffix(".brs"))
        if script in files and "pkg:/" + script not in siblings:
            raise ValueError(f"Missing sibling script: {component}")
        if document.get("extends") == "Task" and script in files:
            callback = re.search(rb'\bm\.top\.functionName\s*=\s*"(?P<name>\w+)"', files[script])
            if not callback or not re.search(rb"(?im)^sub\s+" + callback["name"] + rb"\(", files[script]):
                raise ValueError(f"Task callback does not resolve: {component}")
    for name, raw in files.items():
        if name.endswith(".brs"):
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

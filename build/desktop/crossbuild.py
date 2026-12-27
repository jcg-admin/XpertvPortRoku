"""Plan de entradas Desktop; no compila, archiva ni activa herramientas."""

import argparse
import hashlib
import json
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / ".agents/tools"))
from desktop_source_layout import desktop_source_path
EXPECTED = "8a7e348538e7eb91351696911689f49e3d4f63f8bab517432bbe159b8b1104a2"


def file_identity(root, path):
    """Registra los bytes exactos usados como entrada del plan."""
    data = path.read_bytes()
    return {
        "path": path.relative_to(root).as_posix(),
        "bytes": len(data),
        "sha256": hashlib.sha256(data).hexdigest(),
    }


def verify_compile_input(project, source):
    """Comprueba las declaraciones locales; no evalúa ni ejecuta MSBuild."""
    try:
        tree = ET.fromstring(project.read_bytes())
    except ET.ParseError as error:
        raise ValueError(f"Invalid Desktop project XML: {project.name}") from error
    defaults = list(tree.iter("EnableDefaultCompileItems"))
    direct_defaults = [item for group in tree.findall("./PropertyGroup") if not group.attrib
                       for item in group.findall("./EnableDefaultCompileItems") if not item.attrib]
    includes = list(tree.iter("Compile"))
    direct = [item for group in tree.findall("./ItemGroup") if not group.attrib
              for item in group.findall("./Compile")]
    if (tree.tag != "Project" or defaults != direct_defaults
            or [item.text for item in defaults] != ["false"] or direct != includes
            or [item.attrib for item in includes] != [{"Include": source.name}]):
        raise ValueError(f"Unexpected compile source in Desktop project: {project.name}")


def source_plan(root):
    """Identifica fuentes y proyectos activos sin construir artefactos."""
    root = root.resolve(strict=True)
    plan = {
        "compiler": "Roslyn 8.0.428",
        "framework_references_sha256": EXPECTED,
        "installer_resource": "explicit_authorized_channel",
        "built": False,
        "package_generated": False,
    }
    for component in ("bridge", "installer"):
        path = desktop_source_path(root, component)
        project = path.with_suffix(".csproj")
        if not project.is_file() or project.resolve(strict=True) != project:
            raise ValueError(f"Missing or indirect Desktop project: {project.relative_to(root)}")
        verify_compile_input(project, path)
        plan[component] = file_identity(root, path)
        plan[component]["project"] = file_identity(root, project)
    return plan


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.parse_args()
    print(json.dumps(source_plan(ROOT), indent=2, sort_keys=True))


if __name__ == "__main__":
    main()

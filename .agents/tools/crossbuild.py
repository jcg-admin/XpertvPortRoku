"""Plan de entradas Desktop; no compila, archiva ni activa herramientas."""

import argparse
import hashlib
import json
from pathlib import Path

from desktop_source_layout import desktop_source_path


ROOT = Path(__file__).resolve().parents[2]
EXPECTED = "8a7e348538e7eb91351696911689f49e3d4f63f8bab517432bbe159b8b1104a2"


def source_plan(root):
    """Identifica sólo las dos fuentes activas; exige adjudicación para construir."""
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
        data = path.read_bytes()
        plan[component] = {
            "path": path.relative_to(root).as_posix(), "bytes": len(data),
            "sha256": hashlib.sha256(data).hexdigest(),
        }
    return plan


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.parse_args()
    print(json.dumps(source_plan(ROOT), indent=2, sort_keys=True))


if __name__ == "__main__":
    main()

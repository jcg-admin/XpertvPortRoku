"""Localiza fuentes activas sin modificar localizadores de recibos Git."""

import argparse
from pathlib import Path


_SOURCE_PATHS = {
    "bridge": ("xupertv-desktop/bridge/XuperTvBridge.cs", "desktop/bridge/XuperTvBridge.cs", "xupertv-roku/installer/XuperTvBridge.cs",
               "XuperTV Roku vmanguangua fixed/installer/XuperTvBridge.cs"),
    "installer": (
        "xupertv-desktop/installer/XuperTvInstaller.cs",
        "desktop/installer/XuperTvInstaller.cs",
        "xupertv-roku/installer/XuperTvInstaller.cs",
        "XuperTV Roku vmanguangua fixed/installer/XuperTvInstaller.cs",
    ),
}


def desktop_source_path(root: Path, component: str) -> Path:
    """Admite un solo archivo explícito para el componente solicitado."""
    if component not in _SOURCE_PATHS:
        raise ValueError(f"Unknown Desktop component: {component}")
    root = root.resolve(strict=True)
    paths = [root / relative for relative in _SOURCE_PATHS[component]]
    present = [path for path in paths if path.exists() or path.is_symlink()]
    if len(present) != 1:
        raise ValueError(f"Expected exactly one {component} source")
    path = present[0]
    if not path.is_file() or path.resolve(strict=True) != path:
        raise ValueError(f"Expected a regular in-tree {component} source")
    return path


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("component", choices=tuple(_SOURCE_PATHS))
    arguments = parser.parse_args()
    try:
        print(desktop_source_path(arguments.root, arguments.component))
    except (OSError, ValueError) as error:
        parser.exit(2, f"{error}\n")

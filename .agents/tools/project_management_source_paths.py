"""Separa localizadores históricos del árbol físico de trabajo."""

HISTORICAL_APP = "XuperTV Roku vmanguangua fixed"
CURRENT_APP = "xupertv-roku"
APP_ROOTS = (HISTORICAL_APP, CURRENT_APP)


def app_relative(path):
    """Devuelve un localizador de paquete sin alterar la referencia recibida."""
    root, separator, relative = path.partition("/")
    if not separator or root not in APP_ROOTS or not relative:
        raise ValueError(f"Not an application source locator: {path}")
    return relative


def current_path(root, locator):
    """Proyecta sólo la raíz conocida; rechaza dos árboles coexistentes."""
    if locator.partition("/")[0] not in APP_ROOTS:
        return root / locator
    relative = app_relative(locator)
    if relative in ("installer/XuperTvBridge.cs", "installer/XuperTvInstaller.cs"):
        from desktop_source_layout import desktop_source_path

        component = "bridge" if relative.endswith("Bridge.cs") else "installer"
        return desktop_source_path(root, component)
    candidates = [name for name in APP_ROOTS if (root / name).is_dir()]
    if len(candidates) != 1:
        raise ValueError(f"Expected exactly one current application root: {candidates}")
    return root / candidates[0] / app_relative(locator)


def revision_app(root, revision):
    """Localiza la raíz exacta de un objeto Git sin tocar el checkout."""
    import subprocess

    listing = subprocess.check_output(
        ["git", "-C", str(root), "ls-tree", "--name-only", "-z", revision, "--", *APP_ROOTS]
    ).decode().split("\0")
    matches = [name for name in listing if name]
    if len(matches) != 1:
        raise ValueError(f"Expected one application root in {revision}: {matches}")
    return matches[0]

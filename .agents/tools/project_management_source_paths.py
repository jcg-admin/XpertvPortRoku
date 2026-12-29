"""Separa localizadores históricos del árbol físico de trabajo."""

from pathlib import PurePosixPath
import subprocess

HISTORICAL_APP = "XuperTV Roku vmanguangua fixed"
CURRENT_APP = "xupertv-roku"
APP_ROOTS = (HISTORICAL_APP, CURRENT_APP)
SPLIT_ROOTS = ("xupertv-app/src", "xupertv-lib/src")
SOURCE_ROOTS = APP_ROOTS + SPLIT_ROOTS
LIBRARY_DESCRIPTOR = "xupertv-lib/src/manifest"


def layout(present):
    """Distingue un árbol histórico del par de raíces, sin admitir mezclas."""
    roots = tuple(name for name in SOURCE_ROOTS if name in present)
    if roots == SPLIT_ROOTS or (len(roots) == 1 and roots[0] in APP_ROOTS):
        return roots
    raise ValueError(f"Expected exactly one application layout: {roots}")


def worktree_roots(root):
    for prefix in SOURCE_ROOTS:
        path = root / prefix
        if path.is_symlink() or ((root / prefix.split("/")[0]).is_symlink()):
            raise ValueError(f"Indirect application root: {prefix}")
    return layout({name for name in SOURCE_ROOTS if (root / name).is_dir()})


def scoped_relative(relative):
    if (not relative or any(part in ("", ".", "..") for part in relative.split("/"))
            or "\\" in relative or PurePosixPath(relative).is_absolute()):
        raise ValueError(f"Invalid package-relative source: {relative}")
    return relative


def app_relative(locator):
    """Devuelve un localizador de paquete sin alterar la referencia recibida."""
    for name in SOURCE_ROOTS:
        if locator.startswith(name + "/"):
            return scoped_relative(locator[len(name) + 1:])
    raise ValueError(f"Not an application source locator: {locator}")


def current_path(root, locator):
    """Localiza un único archivo en la proyección física vigente."""
    if not any(locator.startswith(name + "/") for name in SOURCE_ROOTS):
        return root / locator
    relative = app_relative(locator)
    if relative in ("installer/XuperTvBridge.cs", "installer/XuperTvInstaller.cs"):
        from desktop_source_layout import desktop_source_path

        component = "bridge" if relative.endswith("Bridge.cs") else "installer"
        return desktop_source_path(root, component)
    roots = worktree_roots(root)
    candidates = [root / name / relative for name in roots]
    located = [path for path in candidates if path != root / LIBRARY_DESCRIPTOR
               and (path.exists() or path.is_symlink())]
    if len(located) > 1:
        raise ValueError(f"Ambiguous application source: {relative}")
    return located[0] if located else candidates[0]


def git(root, *args):
    return subprocess.check_output(["git", "-C", str(root), *args])


def revision_app(root, revision):
    """Localiza la raíz exacta de un objeto histórico sin tocar el checkout."""
    listing = git(root, "ls-tree", "--name-only", "-z", revision, "--", *APP_ROOTS)
    matches = list(filter(None, listing.decode().split("\0")))
    if len(matches) != 1:
        raise ValueError(f"Expected one application root in {revision}: {matches}")
    return matches[0]


def source_inventory(paths):
    """Relaciona la identidad pkg-relative con un solo archivo físico."""
    by_relative = {}
    for physical in paths:
        if physical == LIBRARY_DESCRIPTOR:
            continue
        relative = app_relative(physical)
        if relative in by_relative:
            raise ValueError(f"Ambiguous application source: {relative}")
        by_relative[relative] = physical
    return by_relative


def revision_source_inventory(root, revision):
    """Lee el mapa de un objeto Git, sin redirigirlo al checkout vigente."""
    entries = git(root, "ls-tree", "-r", "-z", revision, "--", *SOURCE_ROOTS)
    paths, prefixes = [], set()
    for entry in filter(None, entries.decode().split("\0")):
        identity, path = entry.split("\t", 1)
        if identity.split()[0] not in ("100644", "100755"):
            raise ValueError(f"Indirect application source: {path}")
        prefixes.update(name for name in SOURCE_ROOTS if path.startswith(name + "/"))
        paths.append(path)
    layout(prefixes)
    return source_inventory(paths)


def worktree_source_inventory(root):
    """Examina archivos efectivos, incluidos los cambios todavía en staging."""
    paths = []
    for name in worktree_roots(root):
        for path in (root / name).rglob("*"):
            if path.is_symlink():
                raise ValueError(f"Indirect application source: {path}")
            if path.is_file():
                paths.append(path.relative_to(root).as_posix())
    return source_inventory(paths)


DESKTOP_TRANSITION_RECEIPT = (
    ".agents/workspace/build-engineering/runs/coord-legacy-root-retirement/receipt.json"
)
DESKTOP_READER_RECEIPT = ".agents/workspace/build-engineering/runs/coord-owned-recipes/receipt.json"
DESKTOP_TRANSITION_PATHS = {
    "XuperTvBridge.cs": "bridge",
    "XuperTvInstaller.cs": "installer",
}


INSTALLER_ARCHIVE_RECEIPT = (
    ".agents/workspace/build-engineering/runs/coord-two-product-scope/installer-retirement.json"
)


def desktop_evidence_bytes(root, locator):
    """Lee el Installer sólo desde Git cuando se audita evidencia archivada."""
    receipt_path = root / INSTALLER_ARCHIVE_RECEIPT
    if not locator.endswith("/installer/XuperTvInstaller.cs") or not receipt_path.is_file():
        return current_path(root, locator).read_bytes()

    import hashlib
    import json
    import subprocess

    def git(*args):
        return subprocess.check_output(["git", "-C", str(root), *args])

    receipt = json.loads(receipt_path.read_bytes())
    if (receipt["scope"] != "installer_historical_not_required"
            or receipt["authority"] != "Dirección" or receipt["prod_built"] is not False
            or receipt["active_products"] != ["roku", "bridge"]
            or receipt["new_native_execution"] != "NOT_RUN"):
        raise ValueError("Installer history cannot stand for an active product")
    revision = receipt["archive_commit"]
    git("merge-base", "--is-ancestor", revision, "HEAD")
    expected = "xupertv-desktop/installer/XuperTvInstaller.cs"
    if expected not in receipt["archived_files"]:
        raise ValueError("Missing archived Installer source")
    for path, identity in receipt["archived_files"].items():
        if (root / path).exists() or (root / path).is_symlink() or git("ls-tree", "HEAD", "--", path):
            raise ValueError(f"Retired Installer path is still active: {path}")
        blob = git("rev-parse", f"{revision}:{path}").decode().strip()
        data = git("show", f"{revision}:{path}")
        if identity != {"git_blob": blob, "sha256": hashlib.sha256(data).hexdigest(),
                        "size_bytes": len(data)}:
            raise ValueError(f"Archived Installer evidence differs: {path}")
        if path == expected:
            source = data
    return source


def historical_desktop_bytes(root, locator, active):
    """Aclara la preimagen histórica sin cualificar las fuentes nuevas."""
    import hashlib
    import json
    import subprocess

    prefix, separator, filename = locator.partition("/installer/")
    component = DESKTOP_TRANSITION_PATHS.get(filename)
    receipt_path = root / DESKTOP_TRANSITION_RECEIPT
    if prefix not in APP_ROOTS or not separator or component is None or not receipt_path.is_file():
        return active

    def git(*args):
        return subprocess.check_output(["git", "-C", str(root), *args])

    receipt = json.loads(receipt_path.read_bytes())
    before = receipt["base_commit"]
    after = receipt["desktop_transition"]["source_revision"]
    scope = receipt["desktop_transition"]
    expected_path = f"xupertv-desktop/{component}/{filename}"
    git("merge-base", "--is-ancestor", before, after)
    git("merge-base", "--is-ancestor", after, "HEAD")
    earlier = git("show", f"{before}:{expected_path}")
    latest = git("show", f"{after}:{expected_path}")
    witness = scope["sources"][component]
    if (scope["physical"] != "NOT_RUN" or scope["built"] is not False
            or after != receipt["tested_source_revision"] or after == before
            or hashlib.sha256(earlier).hexdigest() != witness["before_sha256"]
            or hashlib.sha256(latest).hexdigest() != witness["after_sha256"]):
        raise ValueError(f"Desktop successor bytes are not admitted: {expected_path}")
    followup_path = root / DESKTOP_READER_RECEIPT
    if component == "installer" and followup_path.is_file():
        followup = json.loads(followup_path.read_bytes())
        successor = followup["source_revision"]
        git("merge-base", "--is-ancestor", after, successor)
        git("merge-base", "--is-ancestor", successor, "HEAD")
        current = git("show", f"{successor}:{expected_path}")
        if (followup["before_revision"] != after or followup["path"] != expected_path
                or hashlib.sha256(latest).hexdigest() != followup["before_sha256"]
                or hashlib.sha256(current).hexdigest() != followup["after_sha256"]
                or followup["physical"] != "NOT_RUN" or followup["product_built"] is not False):
            raise ValueError("Installer reader successor receipt differs")
        folder = followup_path.parent
        checked = {}
        for file in ("installer-reader-before.log", "installer-reader-after.log", "desktop-portable.log"):
            checked[file] = (folder / file).read_bytes()
            if hashlib.sha256(checked[file]).hexdigest() != followup["evidence"][file]:
                raise ValueError("Installer successor evidence differs")
        if (checked["installer-reader-before.log"] != checked["installer-reader-after.log"]
                or checked["installer-reader-after.log"].splitlines() !=
                [b"absent PASS", b"empty PASS", b"17,42,9 PASS"]
                or sum(line.startswith(b"PASS ") for line in checked["desktop-portable.log"].splitlines()) != 78
                or any(line.startswith(b"FAIL ") for line in checked["desktop-portable.log"].splitlines())):
            raise ValueError("Installer successor portable result differs")
        latest = current
    if active != latest:
        raise ValueError(f"Desktop successor bytes are not admitted: {expected_path}")
    return earlier

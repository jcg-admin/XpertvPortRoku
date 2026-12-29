"""Identidades deterministas del cierre de herramientas Git de una receta."""

from hashlib import sha256
from pathlib import Path, PurePosixPath
import re
import subprocess

from prepare_sources import git, remember_portable_member


OID = re.compile(r"[a-f0-9]{40}")
TREE_MODE = re.compile(rb"(100644|100755) blob ([a-f0-9]{40})")
MUTABLE_AUTHORITY = "build/roku-only/qualification_gate.json"


def _read_git_input(revision, name, *, modes):
    if not isinstance(revision, str) or not OID.fullmatch(revision) or revision == "0" * 40:
        raise ValueError("Expected an exact recipe Git commit")
    try:
        kind = git("cat-file", "-t", revision).strip()
    except subprocess.CalledProcessError as error:
        raise ValueError("Expected an exact local recipe Git commit") from error
    if kind != b"commit":
        raise ValueError("Expected an exact recipe Git commit, not a tag or tree")
    path = PurePosixPath(name)
    if (not name or path.is_absolute() or path.as_posix() != name
            or any(part in (".", "..") for part in path.parts)):
        raise ValueError("Invalid exact recipe path")
    remember_portable_member(name, {})
    entry = git("--literal-pathspecs", "ls-tree", "-z", revision, "--", name)
    metadata, separator, tracked = entry.partition(b"\t")
    match = TREE_MODE.fullmatch(metadata)
    if not separator or tracked != name.encode("utf-8") + b"\0" or not match or match[1] not in modes:
        raise ValueError(f"Expected a regular historic Git input: {name}")
    return match[1].decode("ascii"), git("cat-file", "blob", match[2].decode("ascii"))


def regular_git_blob(revision, path):
    """Preserva la exigencia de modo 100644 de los contratos históricos."""
    _, raw = _read_git_input(revision, path, modes=(b"100644",))
    return raw


def git_recipe_files(revision, paths, *, excluded=(), checkout=None):
    """Mide tamaño, modo y hash de un cierre explícito; no infiere importaciones."""
    selected = tuple(paths)
    if not selected or len(selected) != len(set(selected)):
        raise ValueError("Require a nonempty unique recipe closure")
    exclusions = {name.casefold() for name in (*excluded, MUTABLE_AUTHORITY)}
    root = Path(checkout).resolve(strict=True) if checkout is not None else None
    aliases, result = {}, {}
    for name in sorted(selected):
        if name.casefold() in exclusions:
            raise ValueError(f"Recipe closure contains excluded policy or data: {name}")
        remember_portable_member(name, aliases)
        mode, raw = _read_git_input(revision, name, modes=(b"100644", b"100755"))
        if root is not None:
            file = root / name
            if file.resolve(strict=True) != file or not file.is_file():
                raise ValueError(f"Expected a direct regular checkout recipe file: {name}")
            observed = file.read_bytes()
            if observed != raw and observed.replace(b"\r\n", b"\n") != raw:
                raise ValueError(f"Checkout recipe differs from its Git blob: {name}")
        result[name] = {"mode": mode, "bytes": len(raw), "sha256": sha256(raw).hexdigest()}
    return result

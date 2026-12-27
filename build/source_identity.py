"""Distingue la identidad de un blob Git de los bytes locales."""

import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import subprocess
import sys


def source_identity(root: Path, revision: str, path: str) -> dict:
    """Lee ambos contenidos sin aplicar filtros ni convertir finales de línea."""
    portable = PurePosixPath(path)
    if (portable.is_absolute() or path != portable.as_posix()
            or path == "." or ".." in portable.parts or any(c in path for c in "\\:")):
        raise ValueError("Expected a repository-relative POSIX path")
    if not re.fullmatch(r"(?:[0-9a-f]{40}|[0-9a-f]{64})", revision):
        raise ValueError("Expected a full commit object ID")
    root = root.resolve(strict=True)
    git = ["git", "--no-replace-objects", "-C", str(root)]
    resolved = subprocess.check_output(
        [*git, "rev-parse", "--verify", f"{revision}^{{commit}}"], timeout=10
    ).decode("ascii").strip()
    if resolved != revision:
        raise ValueError("Expected an exact commit object")
    canonical = subprocess.check_output(
        [*git, "cat-file", "blob", f"{revision}:{path}"], timeout=10
    )
    worktree = root.joinpath(*portable.parts).read_bytes()
    return {
        "revision": revision,
        "path": path,
        "git_blob_sha256": hashlib.sha256(canonical).hexdigest(),
        "worktree_sha256": hashlib.sha256(worktree).hexdigest(),
        "byte_identical": worktree == canonical,
    }


def main() -> int:
    """Emite un recibo de identidad, no una aceptación de compilación."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("repository", type=Path)
    parser.add_argument("revision")
    parser.add_argument("path")
    args = parser.parse_args()
    try:
        print(json.dumps(source_identity(args.repository, args.revision, args.path)))
    except (OSError, ValueError, subprocess.SubprocessError) as exc:
        print(f"Source identity unavailable: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

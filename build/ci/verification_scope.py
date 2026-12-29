"""Clasifica el impacto del delta Git; ante incertidumbre exige CI completa."""
import argparse
import os
from pathlib import Path
import re
import subprocess


OID = re.compile(r"[0-9a-f]{40}")
DOCUMENT = re.compile(rb"doc/(?:[A-Za-z0-9_.-]+/)*[A-Za-z0-9_.-]+\.(?:rst|md)")
ZERO = "0" * 40
REPOSITORY_OVERRIDES = (
    "GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE", "GIT_OBJECT_DIRECTORY",
    "GIT_ALTERNATE_OBJECT_DIRECTORIES", "GIT_COMMON_DIR", "GIT_NAMESPACE",
    "GIT_GRAFT_FILE", "GIT_SHALLOW_FILE",
)


def git(root, *args):
    # El perfil y la verificación deben inspeccionar el mismo checkout.
    env = os.environ.copy()
    for key in REPOSITORY_OVERRIDES:
        env.pop(key, None)
    env.update(GIT_NO_LAZY_FETCH="1", GIT_TERMINAL_PROMPT="0")
    return subprocess.check_output(
        ["git", "--no-replace-objects", "-c", "protocol.allow=never", *args],
        cwd=root,
        env=env,
    )


def exact_commit(root, oid):
    if not OID.fullmatch(oid) or oid == ZERO:
        raise ValueError("Expected exact Git commit")
    if git(root, "cat-file", "-t", oid).strip() != b"commit":
        raise ValueError("Expected a commit object")


def documents(root, base, head):
    raw = git(root, "diff", "--raw", "--no-abbrev", "--no-renames", "-z",
              base, head, "--")
    if not raw:
        return None
    if not raw.endswith(b"\0"):
        raise ValueError("Malformed Git diff")
    records = raw[:-1].split(b"\0")
    if len(records) % 2:
        raise ValueError("Malformed Git diff records")
    changed = []
    for header, path in zip(records[::2], records[1::2]):
        parts = header.split()
        if len(parts) != 5 or not header.startswith(b":"):
            raise ValueError("Malformed Git raw header")
        before_mode, after_mode, _, blob, status = parts
        if (status not in (b"A", b"M") or before_mode not in (b":000000", b":100644")
                or after_mode != b"100644" or not DOCUMENT.fullmatch(path)
                or not OID.fullmatch(blob.decode("ascii"))):
            return None
        changed.append((path, blob))
    return changed


def select(root, base, head, target, review=False, check=False):
    """Sólo cambios de texto documental en develop pueden omitir suites."""
    exact_commit(root, head)
    if target != "develop" or base == ZERO:
        return "full"
    exact_commit(root, base)
    if git(root, "rev-parse", "--is-shallow-repository").strip() != b"false":
        raise ValueError("Expected complete Git history")
    if review:
        common = git(root, "merge-base", "--all", base, head).decode().splitlines()
        if len(common) != 1:
            raise ValueError("Expected a unique common review base")
        base = common[0]
        exact_commit(root, base)
    else:
        try:
            git(root, "merge-base", "--is-ancestor", base, head)
        except subprocess.CalledProcessError as error:
            raise ValueError("Expected ancestral integration base") from error
    changed = documents(root, base, head)
    if changed is None:
        return "full"
    if check:
        for path, blob in changed:
            text = git(root, "cat-file", "blob", blob.decode("ascii")).decode("utf-8")
            if not text.strip() or any(
                line.startswith(("<<<<<<< ", ">>>>>>> ", "||||||| "))
                for line in text.splitlines()
            ):
                raise ValueError(f"Invalid documentation: {path!r}")
    return "documentation"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base", required=True)
    parser.add_argument("--head", required=True)
    parser.add_argument("--target", required=True)
    parser.add_argument("--review", action="store_true")
    parser.add_argument("--check-documents", action="store_true")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[2]
    try:
        profile = select(root, args.base, args.head, args.target,
                         args.review, args.check_documents)
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        parser.error(str(error))
    if args.check_documents and profile != "documentation":
        parser.error("Expected a documentation-only diff")
    print(profile)


if __name__ == "__main__":
    main()

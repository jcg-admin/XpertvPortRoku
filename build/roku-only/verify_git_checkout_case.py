"""Comprueba capitalización de un árbol Git y de sus rutas materializadas."""

import argparse
from collections import defaultdict
import json
import os
from pathlib import Path, PurePosixPath
import subprocess


def git(root, *args):
    return subprocess.check_output(["git", "-C", str(root), *args], stderr=subprocess.PIPE)


def git_tree(root, revision):
    """Incluye directorios: Docs/a y docs/b también colisionan."""
    entries = {}
    for item in git(root, "ls-tree", "-rtz", "--full-tree", revision).split(b"\0"):
        if not item:
            continue
        metadata, path = item.split(b"\t", 1)
        kind = metadata.split()[1].decode("ascii")
        entries[path.decode("utf-8")] = kind
    return entries


def folded_names(entries):
    grouped = defaultdict(list)
    for path in entries:
        grouped[path.casefold()].append(path)
    return grouped


def checkout_errors(root, entries):
    """os.scandir conserva la grafía real incluso en un FS no sensible."""
    expected = defaultdict(dict)
    for name, kind in entries.items():
        path = PurePosixPath(name)
        expected[path.parent.as_posix()][path.name] = (name, kind)
    discrepancies = []
    for parent, names in sorted(expected.items()):
        try:
            with os.scandir(root / parent) as directory:
                actual = {entry.name: entry.is_dir(follow_symlinks=False) for entry in directory}
        except OSError:
            discrepancies.append({"parent": parent, "reason": "unreadable_or_missing_directory"})
            continue
        observed = folded_names(actual)
        for child, (name, kind) in sorted(names.items()):
            variants = sorted(other for other in observed[child.casefold()] if other != child)
            if child not in actual:
                discrepancies.append({"path": name, "reason": "checkout_case_mismatch" if variants else
                                      "missing_entry", "observed": variants})
            elif variants:
                discrepancies.append({"path": name, "reason": "checkout_case_alias", "observed": variants})
            elif actual[child] != (kind in ("tree", "commit")):
                discrepancies.append({"path": name, "reason": "checkout_entry_type_mismatch"})
    return discrepancies


def inspect(root, reference="HEAD", base=None):
    """No modifica el árbol; no sustituye cualificación Windows/NTFS."""
    root = Path(git(root, "rev-parse", "--show-toplevel").decode().strip())
    revision = git(root, "rev-parse", "--verify", reference + "^{commit}").decode().strip()
    head = git(root, "rev-parse", "--verify", "HEAD").decode().strip()
    entries = git_tree(root, revision)
    current = folded_names(entries)
    collisions = sorted(sorted(values) for values in current.values() if len(values) > 1)
    changes = []
    if base:
        previous = folded_names(git_tree(root, base))
        for key in sorted(current.keys() & previous.keys()):
            if len(current[key]) == len(previous[key]) == 1 and current[key] != previous[key]:
                changes.append([previous[key][0], current[key][0]])
    blockers = ([{"reason": "checkout_revision_mismatch"}] if head != revision else
                checkout_errors(root, entries))
    return {"ok": not collisions and not blockers, "revision": revision,
            "entries": len(entries), "case_collisions": collisions,
            "case_only_changes": changes, "checkout_discrepancies": blockers,
            "windows_native": "NOT_RUN"}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("repository", type=Path)
    parser.add_argument("--ref", default="HEAD")
    parser.add_argument("--base")
    args = parser.parse_args()
    report = inspect(args.repository, args.ref, args.base)
    print(json.dumps(report, indent=2, ensure_ascii=False))
    return 0 if report["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())

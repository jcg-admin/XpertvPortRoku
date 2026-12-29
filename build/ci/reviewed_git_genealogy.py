"""Coteja una genealogía Git revisada, sin importar ni cambiar referencias."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess

OID = re.compile(r"[0-9a-f]{40}")
SHA = re.compile(r"[0-9a-f]{64}")
MAX_MANIFEST = 1024 * 1024
MAX_BLOB = 16 * 1024 * 1024
MAX_COMMITS = 128
GIT_ENV = {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
GIT_ENV.update(GIT_NO_REPLACE_OBJECTS="1", GIT_NO_LAZY_FETCH="1", GIT_OPTIONAL_LOCKS="0",
               GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull,
               GIT_TERMINAL_PROMPT="0", LC_ALL="C")


def require(condition, message):
    if not condition:
        raise ValueError(message)


def git(repo, *args):
    return subprocess.run(["git", "-C", str(repo), "-c", "protocol.allow=never", *args],
                          env=GIT_ENV, check=True, capture_output=True,
                          stdin=subprocess.DEVNULL, timeout=30).stdout


def sha256(raw):
    return hashlib.sha256(raw).hexdigest()


def unique_pairs(items):
    value = dict(items)
    require(len(value) == len(items), "Duplicate genealogy key")
    return value


def canonical(data):
    return json.dumps(data, sort_keys=True, ensure_ascii=True)


def read_manifest(path, pin, base, head):
    with path.open("rb") as stream:
        raw = stream.read(MAX_MANIFEST + 1)
    require(len(raw) <= MAX_MANIFEST and SHA.fullmatch(pin) and sha256(raw) == pin,
            "Genealogy manifest digest differs")
    record = json.loads(raw, object_pairs_hook=unique_pairs)
    require(type(record) is dict and set(record) == {"version", "base", "head", "commits"}
            and type(record["version"]) is int and record["version"] == 1,
            "Invalid genealogy manifest contract")
    require(OID.fullmatch(base) and OID.fullmatch(head) and base != head
            and (record["base"], record["head"]) == (base, head),
            "Genealogy endpoints differ from requested identities")
    commits = record["commits"]
    require(type(commits) is list and 1 <= len(commits) <= MAX_COMMITS,
            "Invalid genealogy commit count")
    for commit in commits:
        require(type(commit) is dict and set(commit) == {"oid", "sha256", "tree", "edges"},
                "Invalid genealogy commit contract")
        require(type(commit["oid"]) is str and OID.fullmatch(commit["oid"]),
                "Invalid reviewed commit identity")
    return record


def blob(repo, mode, oid, cache):
    if mode == "000000" and oid == "0" * 40:
        return None
    require(mode in ("100644", "100755") and OID.fullmatch(oid),
            "Unsupported genealogy edge object type")
    if oid not in cache:
        size = int(git(repo, "cat-file", "-s", oid))
        require(size <= MAX_BLOB and git(repo, "cat-file", "-t", oid).strip() == b"blob",
                "Unsupported genealogy blob")
        raw = git(repo, "cat-file", "blob", oid)
        require(len(raw) == size, "Inconsistent genealogy blob size")
        cache[oid] = (sha256(raw), size)
    digest, size = cache[oid]
    return dict(mode=mode, oid=oid, sha256=digest, size=size)


def edge_delta(repo, parent, head, cache):
    raw = git(repo, "diff-tree", "-r", "--no-abbrev", "--no-renames", "--no-commit-id",
              "--ignore-submodules=none", "--raw", "-z", parent, head)
    if not raw:
        return []
    fields = raw.removesuffix(b"\0").split(b"\0")
    require(len(fields) % 2 == 0, "Invalid genealogy edge delta")
    changes = []
    for meta, name in zip(fields[::2], fields[1::2], strict=True):
        old_mode, new_mode, old, new, status = meta.decode("ascii").removeprefix(":").split()
        require(status in {"A", "D", "M"}, "Unsupported genealogy edge status")
        changes.append(dict(path=name.decode("utf-8"), status=status,
                            old=blob(repo, old_mode, old, cache), new=blob(repo, new_mode, new, cache)))
    return sorted(changes, key=lambda change: change["path"])


def audit(repo, record):
    base, head = record["base"], record["head"]
    git(repo, "merge-base", "--is-ancestor", base, head)
    actual = git(repo, "rev-list", f"--max-count={MAX_COMMITS + 1}", f"{base}..{head}").decode().splitlines()
    expected = [item["oid"] for item in record["commits"]]
    require(len(actual) == len(expected) and set(actual) == set(expected),
            "Genealogy reachability differs from reviewed commits")
    cache = {}
    for item in record["commits"]:
        oid = item["oid"]
        require(git(repo, "cat-file", "-t", oid).strip() == b"commit", "Invalid genealogy object type")
        raw_commit = git(repo, "cat-file", "commit", oid)
        headers = raw_commit.split(b"\n\n", 1)[0].split(b"\n")
        parents = [line[7:].decode("ascii") for line in headers if line.startswith(b"parent ")]
        trees = [line[5:].decode("ascii") for line in headers if line.startswith(b"tree ")]
        require(trees == [item["tree"]] and sha256(raw_commit) == item["sha256"],
                "Genealogy raw commit or tree differs")
        edges = item["edges"]
        require(type(edges) is list and all(type(edge) is dict and set(edge) == {"parent", "changes"}
                                             for edge in edges)
                and [edge["parent"] for edge in edges] == parents,
                "Genealogy ordered parents differ")
        for edge in edges:
            observed = edge_delta(repo, edge["parent"], oid, cache)
            require(canonical(observed) == canonical(edge["changes"]), "Genealogy edge delta differs")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("repository", type=Path)
    parser.add_argument("manifest", type=Path)
    parser.add_argument("sha256")
    parser.add_argument("base")
    parser.add_argument("head")
    args = parser.parse_args()
    try:
        record = read_manifest(args.manifest, args.sha256, args.base, args.head)
        audit(args.repository, record)
    except (OSError, TypeError, ValueError, subprocess.SubprocessError) as error:
        message = str(error) if type(error) is ValueError and str(error).startswith(
            ("Genealogy", "Duplicate", "Invalid", "Unsupported", "Inconsistent")) else "Genealogy verification failed"
        parser.exit(2, f"{message}\n")
    print(f"VERIFIED_LOCAL_GENEALOGY base={args.base} head={args.head} commits={len(record['commits'])}")


if __name__ == "__main__":
    main()

"""Valida la lista confiable de cambios de documentación pública."""

import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess

OID = re.compile(r"[0-9a-f]{40}")
SHA = re.compile(r"[0-9a-f]{64}")
CHECKPOINT_BASE = "0dafd2c842a21f559068396d4282ee3add857904"
CHECKPOINT_TOPIC = (
    "8fb85f45bb955dd3f433f908a404e3162b975620",
    "bec32b6ed5c03db995418c1b4821b682da02c986",
)
CHECKPOINT_HEAD = "afd861da02b23c19082f1bd748bdd4fc8a3ba093"
CHECKPOINT_TREE = "6714c7ff5c71e721d132194acf36651d33f54ba4"
CHECKPOINT_SHA = "162e6478dc8c4f61b70175ba7839c03325f20c60ebb26f6a7fad0aa9fbf1d3a7"
ARCHIVE_REF = re.compile(r"refs/heads/fix/standalone-archive-guard")
ARCHIVE_PATHS = {"build/roku/embedded_archive_guard.py",
                 "build/roku/test_embedded_archive_guard.py"}
SOURCE_REF = re.compile(r"refs/heads/feature/[a-z0-9]+(?:-[a-z0-9]+)*")
SOURCE_PATH = "xupertv-lib/src/components/VideoPlayer/PlaybackMenuRows.brs"
REF = re.compile(r"refs/heads/docs/[a-z0-9]+(?:-[a-z0-9]+)*")
PATH = re.compile(r"doc/quality/[a-z][a-z0-9]*(?:-[a-z0-9]+)*\.rst")
SECRET = re.compile(
    r"-----BEGIN [^\n]{0,40}PRIVATE KEY-----|github_pat_[a-z0-9_]{15,}|"
    r"gh[pousr]_[a-z0-9]{15,}|AKIA[A-Z0-9]{16}|"
    r"(?:access[_ -]?token|password|secret|api[_ -]?key)\s*[:=]\s*[\w/+=-]{12,}|"
    r"https?://[^/\s]+:[^/@\s]+@", re.IGNORECASE)
ZERO = "0" * 40
MAX_TEXT = 64 * 1024


def require(condition, message):
    if not condition:
        raise ValueError(message)


def exact_keys(value, names):
    return type(value) is dict and set(value) == set(names.split())


def unique_pairs(items):
    obj = {}
    for key, value in items:
        require(key not in obj, "Duplicate reviewed manifest key")
        obj[key] = value
    return obj


def matching(pattern, value):
    return type(value) is str and bool(pattern.fullmatch(value))


def digest(data):
    return hashlib.sha256(data).hexdigest()


def read_manifest(path, expected, *, allow_reviewed_source=False, allow_archive_guard=False,
                  allow_archive_checkpoint=False):
    with path.open("rb") as source:
        raw = source.read((128 * 1024) + 1)
    require(len(raw) <= 128 * 1024 and matching(SHA, expected) and digest(raw) == expected,
            "Trusted reviewed manifest digest differs")
    data = json.loads(raw, object_pairs_hook=unique_pairs)
    versions = {1}
    if allow_reviewed_source:
        versions.add(2)
    if allow_archive_guard:
        versions.add(3)
    if allow_archive_checkpoint:
        versions = {4}
    require(exact_keys(data, "version bundle_sha256 base head source_ref target_ref commits")
            and type(data["version"]) is int
            and data["version"] in versions,
            "Unrecognized reviewed manifest contract")
    require(matching(SHA, data["bundle_sha256"]) and matching(OID, data["base"])
            and matching(OID, data["head"]) and ZERO not in (data["base"], data["head"])
            and data["base"] != data["head"], "Invalid reviewed object identity")
    source_lane = data["version"] == 2
    checkpoint_lane = data["version"] == 4
    archive_lane = data["version"] in (3, 4)
    ref_pattern = {1: REF, 2: SOURCE_REF, 3: ARCHIVE_REF, 4: ARCHIVE_REF}[data["version"]]
    require(matching(ref_pattern, data["target_ref"]) and data["source_ref"] == data["target_ref"],
            "Unapproved reviewed reference")
    commits = data["commits"]
    require(type(commits) is list and 1 <= len(commits) <= 32,
            "Unsupported reviewed history size")
    parent, seen = data["base"], {data["base"]}
    source_seen = False
    archive_seen = set()
    for commit in commits:
        require(exact_keys(commit, "oid parent changes") and matching(OID, commit["oid"])
                and commit["parent"] == parent and commit["oid"] not in seen,
                "Expected exact linear reviewed ancestry")
        changes = commit["changes"]
        require(type(changes) is list and 1 <= len(changes) <= 24,
                "Unsupported number of reviewed paths")
        paths = set()
        for change in changes:
            require(exact_keys(change, "path status old new mode sha256 size"),
                    "Unapproved reviewed document change")
            source_change = source_lane and change["path"] == SOURCE_PATH
            archive_change = archive_lane and type(change["path"]) is str and change["path"] in ARCHIVE_PATHS
            approved_path = (archive_change if archive_lane else matching(PATH, change["path"]) or source_change)
            require(approved_path and (not (source_change or archive_change) or change["status"] == "M")
                    and change["path"] not in paths
                    and change["status"] in ("A", "M") and change["mode"] == "100644"
                    and matching(OID, change["old"]) and matching(OID, change["new"])
                    and (change["old"] == ZERO) == (change["status"] == "A")
                    and change["new"] != ZERO and matching(SHA, change["sha256"])
                    and type(change["size"]) is int and 0 < change["size"] <= MAX_TEXT,
                    "Unapproved reviewed document change")
            paths.add(change["path"])
            source_seen = source_seen or source_change
            if archive_change:
                archive_seen.add(change["path"])
        parent = commit["oid"]
        seen.add(parent)
    require(not source_lane or source_seen, "Expected an approved source modification")
    require(not archive_lane or archive_seen == ARCHIVE_PATHS, "Expected both approved archive guard changes")
    if checkpoint_lane:
        require((data["base"], data["head"]) == (CHECKPOINT_BASE, CHECKPOINT_HEAD)
                and tuple(commit["oid"] for commit in commits) == CHECKPOINT_TOPIC,
                "Unapproved archive checkpoint identity")
    else:
        require(parent == data["head"], "Manifest head differs from declared history")
    return data


def git(repo, *args):
    return subprocess.run(["git", "-C", str(repo), *args], check=True, capture_output=True,
                          stdin=subprocess.DEVNULL, timeout=30).stdout


def raw_delta(repo, parent, head):
    return git(repo, "diff-tree", "-r", "--no-abbrev", "--no-renames",
               "--no-commit-id", "--raw", "-z", parent, head)


def audit_checkpoint(repo, base, head, second):
    raw_commit = git(repo, "cat-file", "commit", head)
    headers, message = raw_commit.split(b"\n\n", 1)
    parents = [line[7:] for line in headers.splitlines() if line.startswith(b"parent ")]
    trees = [line[5:] for line in headers.splitlines() if line.startswith(b"tree ")]
    require(parents == [base.encode(), second.encode()], "Unapproved checkpoint parent order")
    require(trees == [CHECKPOINT_TREE.encode()]
            and git(repo, "rev-parse", f"{second}^{{tree}}").strip() == CHECKPOINT_TREE.encode()
            and raw_delta(repo, second, head) == b"",
            "Unapproved checkpoint resolution delta")
    require(raw_delta(repo, base, head) == raw_delta(repo, base, second),
            "Unapproved checkpoint first-parent delta")
    require(digest(raw_commit) == CHECKPOINT_SHA and not SECRET.search(message.decode("utf-8")),
            "Unapproved checkpoint commit bytes")


def audit(repo, record):
    base, head = record["base"], record["head"]
    actual = git(repo, "rev-list", "--reverse", f"{base}..{head}").decode("ascii").splitlines()
    expected_history = [item["oid"] for item in record["commits"]]
    checkpoint_lane = record["version"] == 4
    if checkpoint_lane:
        expected_history.append(head)
    require(actual == expected_history,
            "Imported commit set differs from reviewed manifest")
    for commit in record["commits"]:
        oid, parent = commit["oid"], commit["parent"]
        raw_commit = git(repo, "cat-file", "commit", oid)
        headers, message = raw_commit.split(b"\n\n", 1)
        parents = [part[7:].decode("ascii") for part in headers.splitlines()
                   if part.startswith(b"parent ")]
        require(parents == [parent] and not SECRET.search(message.decode("utf-8")),
                "Unapproved commit ancestry or message")
        pairs = raw_delta(repo, parent, oid).rstrip(b"\0").split(b"\0")
        require(len(pairs) % 2 == 0, "Invalid raw tree delta")
        expected = {item["path"]: item for item in commit["changes"]}
        require(len(pairs) == 2 * len(expected), "Unexpected number of historical changes")
        for metadata, path_bytes in zip(pairs[::2], pairs[1::2], strict=True):
            path = path_bytes.decode("ascii")
            require(path in expected, "Unapproved historical path")
            item = expected.pop(path)
            old_mode, new_mode, old, new, status = metadata.decode("ascii").removeprefix(":").split()
            require((status, old, new, new_mode) == (item["status"], item["old"], item["new"], item["mode"])
                    and old_mode in {"100644", "000000"}, "Historical tree delta differs")
            require(git(repo, "cat-file", "-t", new).strip() == b"blob"
                    and int(git(repo, "cat-file", "-s", new)) == item["size"],
                    "Reviewed document object differs")
            raw = git(repo, "cat-file", "blob", new)
            text = raw.decode("utf-8")
            require(digest(raw) == item["sha256"] and not SECRET.search(text)
                    and all(char in "\n\t" or ord(char) >= 32 and ord(char) != 127 for char in text),
                    "Reviewed document hash or content admission rejected")

    if checkpoint_lane:
        audit_checkpoint(repo, base, head, record["commits"][-1]["oid"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    profile = parser.add_mutually_exclusive_group()
    profile.add_argument("--allow-reviewed-source", action="store_true")
    profile.add_argument("--allow-archive-guard", action="store_true")
    profile.add_argument("--allow-archive-checkpoint", action="store_true")
    parser.add_argument("operation", choices=("read", "audit"))
    parser.add_argument("manifest", type=Path)
    parser.add_argument("manifest_sha256")
    parser.add_argument("repository", nargs="?", type=Path)
    args = parser.parse_args()
    try:
        record = read_manifest(args.manifest, args.manifest_sha256,
                               allow_reviewed_source=args.allow_reviewed_source,
                               allow_archive_guard=args.allow_archive_guard,
                               allow_archive_checkpoint=args.allow_archive_checkpoint)
        if args.operation == "read" and args.repository is None:
            for key in ("bundle_sha256", "base", "head", "source_ref", "target_ref"):
                print(record[key])
        else:
            require(args.operation == "audit" and args.repository, "Expected reviewed Git repository")
            audit(args.repository, record)
    except (KeyError, OSError, ValueError, subprocess.SubprocessError) as error:
        # No imprimir datos de documentos o secretos.
        if type(error) is ValueError and str(error).startswith(("Unapproved", "Trusted", "Unexpected",
                                                               "Invalid", "Expected", "Reviewed",
                                                               "Imported", "Historical", "Unsupported",
                                                               "Manifest", "Duplicate", "Unrecognized")):
            raise SystemExit(str(error)) from None
        raise SystemExit("Reviewed manifest or quarantine rejected") from None


if __name__ == "__main__":
    main()

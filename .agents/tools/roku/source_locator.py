"""Resuelve nombres productivos sin reescribir revisiones o recibos históricos."""
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[3]
MOVES = json.loads((ROOT / "build/roku-only/semantic/runtime_source_moves.json").read_bytes())
COMPONENT_FILES = json.loads((ROOT / "build/roku-only/semantic/component_names.json").read_bytes())["files"]
SOURCE_FILES = json.loads((ROOT / "build/roku-only/semantic/source_names.json").read_bytes())
APP_ROOTS = ("xupertv-roku", "XuperTV Roku vmanguangua fixed")


def alternatives(path):
    group = {path}
    edges = (*MOVES.items(), *COMPONENT_FILES.items(), *SOURCE_FILES.items())
    while True:
        neighbors = {candidate for left, right in edges if left in group or right in group
                     for candidate in (left, right)}
        if neighbors <= group:
            return tuple(sorted(group))
        group.update(neighbors)


def current(root, path):
    selected = [root / name for name in alternatives(path) if (root / name).is_file()]
    if len(selected) != 1:
        raise ValueError(f"Missing or ambiguous product source: {path}")
    return selected[0]


def revision_bytes(repo, revision, path):
    candidates = [f"{app}/{name}" for app in APP_ROOTS for name in alternatives(path)]
    entries = subprocess.check_output(
        ["git", "-C", str(repo), "ls-tree", "-r", "--name-only", "-z", revision, "--", *candidates]
    ).decode().split("\0")
    selected = [entry for entry in entries if entry in candidates]
    if len(selected) != 1:
        raise ValueError(f"Missing or ambiguous product source: {revision}:{path}")
    return subprocess.check_output(["git", "-C", str(repo), "show", f"{revision}:{selected[0]}"])

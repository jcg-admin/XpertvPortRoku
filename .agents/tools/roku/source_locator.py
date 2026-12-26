"""Resuelve nombres productivos sin reescribir revisiones o recibos históricos."""
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[3]
MOVES = json.loads((ROOT / "build/roku-only/semantic/runtime_source_moves.json").read_bytes())
APP_ROOTS = ("xupertv-roku", "XuperTV Roku vmanguangua fixed")


def alternatives(path):
    target = MOVES.get(path, path)
    old = next((name for name, new in MOVES.items() if new == target), target)
    return tuple(dict.fromkeys((target, old)))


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

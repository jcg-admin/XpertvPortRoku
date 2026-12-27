"""Inventario de build por revisión Git y presencia local; no abre blobs."""

import argparse
from collections import Counter
import json
from pathlib import Path, PurePosixPath
import subprocess


CATEGORIES = ("configuration", "script", "fixture", "historical", "temporary", "distributable")

def git(root, *args):
    return subprocess.check_output(["git", "-C", str(root), *args])


def paths(raw):
    return (part.decode("utf-8", "surrogateescape") for part in raw.split(b"\0") if part)


def classify(path, presence):
    p = PurePosixPath(path)
    name = p.name
    if "__pycache__" in p.parts or p.suffix in {".pyc", ".tmp", ".part", ".log"}:
        return "temporary", "cache_or_work_output"
    if p.suffix.lower() in {".zip", ".7z", ".xz", ".pkg", ".exe", ".msi", ".nupkg"}:
        return "distributable", "packaged_artifact_candidate_not_qualified"
    if p.parts[1] == "manifests":
        return "historical", "reproducibility_metadata_not_package"
    if name == "historical-zip.sh" or name == "probe_legacy.py":
        return "historical", "executable_legacy_reference"
    if p.suffix == ".patch":
        if name.startswith("future-"):
            return "configuration", "candidate_source_overlay"
        return "historical", "candidate_profile_overlay"
    if name.startswith("physical-matrix") or name in {"architecture-notes.md", "identity-migration.md"}:
        return "historical", "engineering_reference_not_acceptance"
    if name.endswith("_fixture.brs") or name.startswith("test_") or name.endswith(".test.mjs"):
        return "fixture", "executable_verification_source"
    if "runtime" in p.parts and p.suffix == ".brs":
        return "script", "diagnostic_runtime_source"
    if p.suffix in {".py", ".sh", ".mjs"}:
        return "script", "build_or_verification_entrypoint"
    if path == "build/roku-only/profiles/VideoBridgeFactory.brs":
        return "configuration", "standalone_profile_source_override"
    if name == "build-architecture.md":
        return "configuration", "active_architecture_contract"
    if p.suffix in {".json", ".proj", ".lock", ".sha256"}:
        return "configuration", "contract_or_dependency_metadata"
    if name == "README.md":
        return "historical", "engineering_reference_not_acceptance"
    raise ValueError(f"Unadjudicated build path ({presence}): {path}")


def inventory(root, requested):
    revision = git(root, "rev-parse", "--verify", f"{requested}^{{commit}}").decode().strip()
    head = git(root, "rev-parse", "HEAD").decode().strip()
    rows = []
    for entry in paths(git(root, "ls-tree", "-r", "-z", revision, "--", "build/")):
        metadata, path = entry.split("\t", 1)
        mode, object_type, object_id = metadata.split()
        category, scope = classify(path, "tracked_at_revision")
        rows.append(dict(path=path, presence="tracked_at_revision", category=category, scope=scope,
                         git_mode=mode, git_object_type=object_type, git_object=object_id))
    for presence, flags in (("untracked_local", ()), ("ignored_local", ("-i",))):
        for path in paths(git(root, "ls-files", "-z", "-o", *flags, "--exclude-standard", "--", "build/")):
            category, scope = classify(path, presence)
            rows.append(dict(path=path, presence=presence, category=category, scope=scope))
    counts = Counter(r["category"] for r in rows)
    return dict(revision=revision, local_head=head, scope="Git leaves plus local ignored/untracked leaves",
                counts_by_presence=dict(sorted(Counter(r["presence"] for r in rows).items())),
                counts_by_category={key: counts[key] for key in CATEGORIES},
                entries=sorted(rows, key=lambda r: (r["path"], r["presence"])))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("repo", type=Path)
    parser.add_argument("revision")
    args = parser.parse_args()
    print(json.dumps(inventory(args.repo, args.revision), indent=2, ensure_ascii=True))

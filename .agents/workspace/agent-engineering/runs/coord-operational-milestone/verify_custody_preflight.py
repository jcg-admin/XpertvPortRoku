#!/usr/bin/env python3
"""Comprueba procedencia y límites; no importa consumidores históricos."""

import argparse
import ast
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile


AUTHORITY = "dea42692e2e05c8492ccd7365780d7a6afed00f7"
WORKER_QUALITY = "04f629059463b3e15582bb7e26e42b752c936b9b"
QUALITY_TREE = "718fa5b21b817d80b51a785323a9f623664bd78d"
QUALITY_BUNDLE_SHA = "4afac4f6c46c054d1b529655baa2e69bfab106e4877018e42d8bc0ed4fb1b1ec"
DESKTOP_REFERENCE = "44578d0b92968a4738b82b17c10c3fe645f0fae4"
DESKTOP_BASE = "1c03939ffd9e06398843fd80c1218ef7a98b277f"
INTEGRATED_RECIPE = "6815806fabc30afd7ca6c1588b4521e9b872d566"
WORKSPACE = ".agents/workspace"
DIRECTED = f"{WORKSPACE}/agent-engineering/runs/coord-directed-adjudication/evidence"
Q_TASKS = {
    "XPR-TSK-ASIS-Q01-07": ("build-engineering", 115, 6),
    "XPR-TSK-ASIS-Q02-07": ("roku-build-reconstruction", 64, 2),
}
LOCATOR_SOURCE = "research/worker02/inspect_pe.py"
LOCATOR_DESTINATION = (
    f"{WORKSPACE}/bridge-decompilation/runs/desktop-historical-root/inspect_pe.py"
)
D05_TRACE = (
    f"{WORKSPACE}/bridge-decompilation/runs/w02-as-is-0004/"
    "XPR-TSK-ASIS-D05-05/source_traceability.json"
)


def require(condition, description):
    if not condition:
        raise ValueError(description)


def git(repository, *arguments):
    settings = {**os.environ, "GIT_TERMINAL_PROMPT": "0", "GIT_OPTIONAL_LOCKS": "0"}
    return subprocess.check_output(
        ["git", "-C", str(repository), *arguments], env=settings, timeout=120
    )


def sha(data):
    return hashlib.sha256(data).hexdigest()


def blob(repository, revision, path):
    return git(repository, "show", f"{revision}:{path}")


def identity(repository, revision, path):
    data = blob(repository, revision, path)
    return {
        "git_blob": git(repository, "rev-parse", f"{revision}:{path}").decode().strip(),
        "sha256": sha(data),
        "size": len(data),
    }


def objects(value):
    if isinstance(value, dict):
        yield value
        for item in value.values():
            yield from objects(item)
    elif isinstance(value, list):
        for item in value:
            yield from objects(item)


def verify_quality(repository, parent, revision):
    report = {}
    for task, (unit, locator_count, reserved_count) in Q_TASKS.items():
        base = f"{WORKSPACE}/{unit}/runs/w03-as-is-0006/{task}"
        reserved = json.loads(blob(repository, revision, f"{base}/reserved_execution_decisions.json"))
        require(reserved["task"] == task, f"{task}: unexpected reservation record")
        require(reserved["prohibited_operations_executed"] == 0, f"{task}: unexpected execution")
        require(reserved["retirement_authorized"] is False, f"{task}: retirement authorized")
        operations = []
        for operation in reserved["operations"]:
            entry = operation["inputs"]
            path = entry["path"]
            require(entry["revision"] == WORKER_QUALITY, f"{task}: foreign parent for {path}")
            require(operation["executed"] is False, f"{task}: executed {path}")
            require(operation["disposition"] == "reserved_pending_authorization", path)
            require(
                operation["command_is_template"] is True
                and bool(operation["required_authority"])
                and bool(operation["effects_and_risks"])
                and bool(operation["closure_evidence"]),
                f"{task}: missing execution boundary for {path}",
            )
            manifest = git(parent, "ls-tree", WORKER_QUALITY, "--", path).decode().strip()
            require(
                manifest == f"{entry['mode']} blob {entry['blob']}\t{path}",
                f"{task}: wrong parent tree entry for {path}",
            )
            require(sha(blob(parent, WORKER_QUALITY, path)) == entry["sha256"], path)
            operations.append(
                {**entry, "disposition": operation["disposition"], "executed": False}
            )
        require(len({x["path"] for x in operations}) == reserved_count == len(operations), task)

        locators = json.loads(blob(repository, revision, f"{DIRECTED}/{task}-locators.json"))
        unique_locators = set()
        for row in locators:
            item = row["record"]
            path, old_revision = item["manifest"], item["manifest_revision"]
            manifest_repo = parent if old_revision == WORKER_QUALITY else repository
            manifest_bytes = blob(manifest_repo, old_revision, path)
            require(sha(manifest_bytes) == item["sha256"], path)
            lines = manifest_bytes.decode().splitlines()
            require(
                [line["line"] for line in item["observed_lines"]] == item["lines"],
                f"{task}: locator line sequence mismatch",
            )
            for line in item["observed_lines"]:
                require(lines[line["line"] - 1] == line["text"], f"{path}:{line['line']}")
            original = item["historical_locator"]
            original_repo = parent if original["revision"] == WORKER_QUALITY else repository
            require(
                sha(blob(original_repo, original["revision"], original["path"])) == original["sha256"],
                f"{task}: locator source {original['path']}",
            )
            unique_locators.add((old_revision, path, tuple(item["lines"])))
        require(len(unique_locators) == len(locators) == locator_count, task)
        report[task] = {
            "locators_verified": len(locators),
            "reserved_operations_verified": operations,
            "consumers_executed": False,
        }
    return report


def verify_desktop(repository, revision):
    historical = (
        "XuperTV-Instalador.exe", "XuperTV-Puente-PC.exe", "XuperTV-v3-fixed.zip",
        "XuperTV-vManguangua-fixed.zip", "research/runs/exec04/rebuild.json",
        "research/runs/exec05/optimized.json",
    )
    recipe = ("build/candidates.py", "build/profile.json", "research/packages.py")
    package_report = "research/worker01/inc-0009/package-results.json"
    report = json.loads(blob(repository, DESKTOP_REFERENCE, package_report))
    records = [
        row for row in report["builds"]
        if row["revision"] == INTEGRATED_RECIPE and row["kind"] == "integrated"
    ]
    require(len(records) == 1, "Missing or duplicate pinned package report")
    profile = json.loads(blob(repository, INTEGRATED_RECIPE, "build/profile.json"))
    require(set(profile["profiles"]) == {"optimized", "diagnostic"}, "Unexpected profiles")
    inspector = identity(repository, DESKTOP_REFERENCE, LOCATOR_SOURCE)
    moves = [
        data for data in objects(json.loads(blob(repository, revision, D05_TRACE)))
        if data.get("source") == LOCATOR_SOURCE
    ]
    require(
        len(moves) == 1 and moves[0]["destination"] == LOCATOR_DESTINATION
        and moves[0]["identity"] == inspector == moves[0]["destination_identity"],
        "D05 trace no longer proves identity-preserving relocation",
    )
    for pinned in (revision, DESKTOP_REFERENCE):
        require(
            not git(repository, "ls-tree", pinned, "--", LOCATOR_DESTINATION),
            f"Guarded locator unexpectedly exists on {pinned}; adjudicate the new input",
        )
    inspector_ast = ast.parse(blob(repository, DESKTOP_REFERENCE, LOCATOR_SOURCE))
    require(
        any(isinstance(node, ast.ClassDef) and node.name == "ManagedImage"
            for node in inspector_ast.body),
        "Pinned inspector does not define ManagedImage",
    )
    source_paths = git(
        repository, "ls-tree", "-r", "--name-only", "-z", INTEGRATED_RECIPE,
        "--", "XuperTV Roku vmanguangua fixed/",
    ).split(b"\0")[:-1]
    require(len(set(source_paths)) == len(source_paths) == 79, "Staging path count changed")
    return {
        "historical_inputs": {path: identity(repository, DESKTOP_BASE, path) for path in historical},
        "pinned_recipe_inputs": {
            path: identity(repository, INTEGRATED_RECIPE, path) for path in recipe
        },
        "package_report": identity(repository, DESKTOP_REFERENCE, package_report),
        "expected_package_not_regenerated": {
            key: records[0]["package"][key] for key in ("bytes", "sha256")
        },
        "profiles": profile["profiles"],
        "staged_source_path_count": len(source_paths),
        "inspect_pe": {
            **inspector, "source": LOCATOR_SOURCE, "required_destination": LOCATOR_DESTINATION,
            "destination_in_reference_or_authority": False,
        },
        "runtime_closure_demonstrated": False,
        "consumers_executed": False,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repository", required=True, type=Path)
    parser.add_argument("--quality-bundle", required=True, type=Path)
    args = parser.parse_args()
    repository, bundle = args.repository.resolve(), args.quality_bundle.resolve()
    require(sha(bundle.read_bytes()) == QUALITY_BUNDLE_SHA, "Incorrect custody bundle")
    git(repository, "bundle", "verify", str(bundle))
    with tempfile.TemporaryDirectory(prefix="xpr-quality-preflight-") as folder:
        parent = Path(folder) / "quality.git"
        git(Path(folder), "clone", "--quiet", "--bare", str(bundle), str(parent))
        tree = git(parent, "rev-parse", f"{WORKER_QUALITY}^{{tree}}").decode().strip()
        require(tree == QUALITY_TREE, "Unexpected quality parent tree")
        git(parent, "fsck", "--strict")
        result = {
            "authority": AUTHORITY,
            "quality_parent": {
                "revision": WORKER_QUALITY, "tree": tree, "bundle_sha256": QUALITY_BUNDLE_SHA,
            },
            "quality": verify_quality(repository, parent, AUTHORITY),
            "desktop": verify_desktop(repository, AUTHORITY),
            "bld07_changed": False,
            "operational_acceptance_claimed": False,
        }
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()

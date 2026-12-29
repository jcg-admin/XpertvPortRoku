"""Reconstruye dos veces el delta Git y el plan Modelo B sin empaquetar."""

import argparse
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory


ROOT = Path(__file__).resolve().parents[2]
OID = re.compile(r"[0-9a-f]{40}")
RED_BASE = "09ce903c3108102ef7f08e338ba379b1ab83350a"


def offline_env():
    """Restringe Git a archivos y evita configuración heredada del ejecutor."""
    env = {key: value for key, value in os.environ.items()
           if not key.startswith(("GIT_", "NODE_", "NPM_CONFIG_", "PYTHON"))}
    return env | dict(GIT_ALLOW_PROTOCOL="file", GIT_TERMINAL_PROMPT="0",
                      GIT_NO_REPLACE_OBJECTS="1", GIT_NO_LAZY_FETCH="1",
                      GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull,
                      NPM_CONFIG_OFFLINE="true", PYTHONNOUSERSITE="1", LC_ALL="C")


def invoke(args, cwd, env, *, input_bytes=None):
    return subprocess.run(args, cwd=cwd, env=env, input=input_bytes,
                          stdout=subprocess.PIPE, check=True, timeout=300).stdout


def git(root, env, *args, input_bytes=None):
    return invoke(["git", "-c", "gc.auto=0", "-c", "maintenance.auto=false",
                   "-c", "core.multiPackIndex=false", *args], root, env,
                  input_bytes=input_bytes)


def rebuild(root, checkout, base, candidate, tree, patch, node, toolchain, env):
    """Materializa el ancestro y demuestra que el delta reproduce el árbol."""
    checkout.mkdir()
    git(checkout, env, "init", "-q", "--template=", "--object-format=sha1")
    git(checkout, env, "fetch", "-q", "--no-tags", "--depth=1", str(root), base)
    git(checkout, env, "checkout", "-q", "--detach", "FETCH_HEAD")
    git(checkout, env, "apply", "--check", "--index", "-", input_bytes=patch)
    git(checkout, env, "apply", "--index", "-", input_bytes=patch)
    if git(checkout, env, "write-tree").decode().strip() != tree:
        raise ValueError("Delta application produced a different Git tree")
    git(checkout, env, "fetch", "-q", "--no-tags", "--depth=1", str(root), candidate)
    git(checkout, env, "fsck", "--strict", "--no-dangling", candidate)
    git(checkout, env, "reset", "-q", "--hard", "FETCH_HEAD")
    if git(checkout, env, "rev-parse", "HEAD").decode().strip() != candidate:
        raise ValueError("Recovered revision differs from selected candidate")
    if git(checkout, env, "status", "--porcelain=v1", "--untracked-files=all"):
        raise ValueError("Offline source checkout is not clean")
    return invoke([sys.executable, "-B", "build/roku/embedded_source_assembly.py",
                   "--revision", candidate, "--node", str(node), "--toolchain", str(toolchain),
                   "--bootstrap-entry-identity"], checkout, env)


def verify_plan(first, second, candidate):
    """Falla si las dos ejecuciones cambian bytes o exceden el alcance fuente."""
    if first != second:
        raise ValueError("Offline Model B plans are not byte-identical")
    plan = json.loads(first)
    if (not isinstance(plan, dict)
            or plan.get("scope") != "roku_embedded_source_assembly_simulation"
            or plan.get("source_revision") != candidate
            or plan.get("package_generated") is not False
            or plan.get("runtime") != "NOT_RUN"
            or plan.get("authorization") != "NOT_CONFERRED"):
        raise ValueError("Unexpected scope, revision or result in Model B source plan")
    inventories = plan.get("planned_source_inventories")
    if (not isinstance(inventories, dict) or inventories.keys() != {"xupertv-app", "xupertv-lib"}
            or any(not isinstance(members, dict) or not members for members in inventories.values())):
        raise ValueError("Missing app or library source inventory")
    return {name: len(members) for name, members in inventories.items()}


def verify_delta(root, candidate, node, toolchain, *, base=RED_BASE):
    if (not OID.fullmatch(candidate) or candidate == "0" * 40
            or not node.is_absolute() or not node.is_file()
            or not toolchain.is_absolute() or not toolchain.is_dir()):
        raise ValueError("Pass an exact commit and absolute installed tool paths")
    env = offline_env()
    if git(root, env, "cat-file", "-t", candidate).strip() != b"commit":
        raise ValueError("Candidate is not an exact local Git commit")
    git(root, env, "merge-base", "--is-ancestor", candidate, "HEAD")
    if not OID.fullmatch(base) or base == candidate:
        raise ValueError("Expected a distinct exact RED baseline")
    git(root, env, "merge-base", "--is-ancestor", base, candidate)
    product_delta = git(root, env, "diff", "--name-only", base, candidate, "--",
                        "xupertv-app/src", "xupertv-lib/src")
    if not product_delta.strip():
        raise ValueError("Candidate has no productive Model B source delta")
    tree = git(root, env, "rev-parse", "--verify", candidate + "^{tree}").decode().strip()
    patch = git(root, env, "diff", "--binary", "--full-index", "--no-ext-diff", base, candidate)
    if not patch:
        raise ValueError("Candidate has no delta from the pinned RED baseline")
    with TemporaryDirectory(prefix="xpr-lab-delta-") as directory:
        work = Path(directory)
        plans = [rebuild(root, work / name, base, candidate, tree, patch, node, toolchain, env)
                 for name in ("first", "second")]
        counts = verify_plan(*plans, candidate)
    return dict(kind="reproducible_offline_integration", status="PASS", revision=candidate,
                from_revision=base, recovered_production_tree=tree,
                git_delta_sha256=sha256(patch).hexdigest(), plan_sha256=sha256(plans[0]).hexdigest(),
                plans_byte_identical=True, stage_file_counts=counts, git_fsck_strict="PASS",
                git_protocol="local file only", tool_dependencies="pinned local Node/BSC",
                package_generated=False, physical="NOT_RUN", runtime="NOT_RUN",
                scope=("Git delta from pinned RED, reapplied twice; exact trees with "
                       "reproducible Model B source plans"),
                qualification="NOT_CONFERRED")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--revision", required=True)
    parser.add_argument("--red-base", default=RED_BASE)
    parser.add_argument("--node", required=True, type=Path)
    parser.add_argument("--toolchain", required=True, type=Path)
    args = parser.parse_args()
    try:
        result = verify_delta(ROOT, args.revision, args.node, args.toolchain, base=args.red_base)
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        parser.error(str(error))
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()

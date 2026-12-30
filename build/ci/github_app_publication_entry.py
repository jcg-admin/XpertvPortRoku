"""Entrada no activada del publicador de workflow; sólo para controlador revisado."""

import argparse
import os
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory

# En -I, sólo módulos de este controlador revisado, no PYTHONPATH.
sys.path.insert(0, str(Path(__file__).resolve().parent))

from github_app_publication import run_stage, PublicationError, require, URL, TARGET

CONTROLLER_ROOT = Path(__file__).resolve().parents[2]
ANCHOR_REF = "refs/heads/feature/experimental-media-engine"
MEMBERS = {"reviewed-workflow.json": 128 * 1024,
           "reviewed-workflow.bundle": 32 * 1024 * 1024}


def git(repo, *args):
    env = {"PATH": "/usr/bin:/bin", "LANG": "C", "LC_ALL": "C",
           "GIT_CONFIG_GLOBAL": os.devnull, "GIT_CONFIG_NOSYSTEM": "1",
           "GIT_NO_REPLACE_OBJECTS": "1", "GIT_NO_LAZY_FETCH": "1",
           "GIT_TERMINAL_PROMPT": "0", "GIT_OPTIONAL_LOCKS": "0",
           "GIT_ALLOW_PROTOCOL": "https"}
    return subprocess.run(["/usr/bin/git", "-C", str(repo),
                           "-c", "http.followRedirects=false", "-c", "credential.helper=", *args],
                          env=env, check=True, capture_output=True, stdin=subprocess.DEVNULL,
                          timeout=120).stdout


def pins(env):
    carrier_ref = env.get("XPR_REVIEWED_WORKFLOW_CARRIER_REF", "")
    carrier = env.get("XPR_REVIEWED_WORKFLOW_CARRIER_SHA", "")
    anchor = env.get("XPR_REVIEWED_WORKFLOW_ANCHOR", "")
    manifest = env.get("XPR_REVIEWED_WORKFLOW_MANIFEST_SHA", "")
    path = env.get("XPR_REVIEWED_WORKFLOW_PATH", "")
    require(re.fullmatch(r"refs/heads/intake/dot/reviewed-workflow-carrier-[a-z0-9-]+", carrier_ref)
            and re.fullmatch(r"\.github/workflows/reviewed-candidate-[a-z0-9-]+\.yml", path)
            and all(re.fullmatch(r"[0-9a-f]{40}", value) and value != "0" * 40
                    for value in (carrier, anchor))
            and re.fullmatch(r"[0-9a-f]{64}", manifest), "Invalid external workflow admission pins")
    return carrier_ref, carrier, anchor, manifest, path


def checked_tips(repo, carrier_ref, carrier, anchor):
    expected = {carrier_ref: carrier, ANCHOR_REF: anchor}
    seen = {}
    for line in git(repo, "ls-remote", "--refs", URL, carrier_ref, ANCHOR_REF, TARGET).decode("ascii").splitlines():
        oid, ref = line.split("\t")
        require(ref in (*expected, TARGET) and ref not in seen
                and re.fullmatch(r"[0-9a-f]{40}", oid), "Unexpected admission reference observation")
        seen[ref] = oid
    require(all(seen.get(ref) == oid for ref, oid in expected.items()), "External carrier or anchor drift")
    return seen.get(TARGET)


def snapshot_inputs(store, directory, carrier):
    inventory = {}
    raw = git(store, "ls-tree", "--full-tree", "-r", "-z", carrier)
    for field in raw.removesuffix(b"\0").split(b"\0"):
        meta, name = field.decode("ascii").split("\t")
        require(name in MEMBERS and name not in inventory and meta.startswith("100644 blob "),
                "Unexpected workflow carrier inventory")
        inventory[name] = meta
    require(set(inventory) == set(MEMBERS), "Incomplete workflow carrier inventory")
    for name, maximum in MEMBERS.items():
        spec = f"{carrier}:{name}"
        size = int(git(store, "cat-file", "-s", spec))
        require(0 < size <= maximum, "Workflow carrier member size rejected")
        data = git(store, "cat-file", "blob", spec)
        require(len(data) == size, "Workflow carrier member size differs")
        with (directory / name).open("xb") as out:
            out.write(data)


def admit_inputs(controller, publisher=None):
    from reviewed_workflow_contract import admit

    require(Path.cwd().resolve() == CONTROLLER_ROOT
            and git(CONTROLLER_ROOT, "rev-parse", "HEAD").decode().strip() == controller
            and not git(CONTROLLER_ROOT, "status", "--porcelain=v1", "--untracked-files=all"),
            "Trusted checkout differs from external controller pin")
    carrier_ref, carrier, anchor, manifest, path = pins(os.environ)
    observed = checked_tips(CONTROLLER_ROOT, carrier_ref, carrier, anchor)
    with TemporaryDirectory(prefix="xpr-workflow-carrier-") as work:
        directory = Path(work)
        store = directory / "inputs.git"
        git(directory, "init", "--bare", "--template=", str(store))
        for ref, oid in ((carrier_ref, carrier), (ANCHOR_REF, anchor)):
            git(store, "fetch", "--no-tags", URL, ref)
            require(git(store, "rev-parse", "FETCH_HEAD").decode().strip() == oid,
                    "Fetched workflow input object differs")
        snapshot_inputs(store, directory, carrier)
        require(checked_tips(CONTROLLER_ROOT, carrier_ref, carrier, anchor) == observed,
                "Admission observation changed during input retrieval")
        def scoped_publisher(quarantine, receipt):
            require(checked_tips(CONTROLLER_ROOT, carrier_ref, carrier, anchor) == observed,
                    "Admission observation changed before publication")
            return publisher(quarantine, receipt)

        return admit(store, directory / "reviewed-workflow.json", directory / "reviewed-workflow.bundle",
                     pin=manifest, anchor=anchor, allowed_paths={path}, observed_target=observed,
                     publisher=scoped_publisher if publisher is not None else None)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("phase", choices=("verify", "stage"))
    args = parser.parse_args()
    try:
        # Importaciones estáticas del controlador revisado, nunca del portador.
        def publish_reviewed(*args):
            from reviewed_workflow_contract import publish_reviewed as publish
            return publish(*args)

        def trusted_git_transport(*args):
            from trusted_workflow_transport import trusted_git_transport as transport
            return transport(*args)

        os.umask(0o077)
        value = run_stage(args.phase, os.environ, admit_inputs, publish_reviewed, trusted_git_transport)
        print(value)
    except Exception:
        parser.exit(2, "Reviewed workflow publication stage rejected\n")


if __name__ == "__main__":
    main()

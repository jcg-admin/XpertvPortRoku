"""Recupera una entrega de workflow exacta, sin relajar el flujo normal Git."""

import argparse
from hashlib import sha256
import json
import os
from pathlib import Path
import subprocess
import tempfile

from branch_flow import clean_head, exact_oid, remote_tip, verify_flow_range
from integrate_bundles_publish import publication_commands

ZERO = "0" * 40
BUNDLE_SHA256 = "ffbe0eacfc5a33498c933f2d081597eae0d2f355ef8e65cdae8f6ad9bf4b2091"
PREREQUISITE = "a088929372c2a95ec4d81f2d5ae23acb22d9e6d6"
ORIGINAL = "0446f47ef3681faaaaa3c4e1372307792011c99e"
WORKFLOW = "6a335cbd48765b2a153c24d9344dd2be2b9850da"
EXPERIMENT = "b0b1353d76f5486dfd23c635aeaaf739fee270f3"
DEVELOP = "b78020c11c40e5f09751c2ebfe45a13f26775d3c"
EXPERIMENT_REF = "refs/heads/feature/experimental-media-engine"
TARGET = "refs/heads/feature/experimental-media-continuity"
INTAKE_PREFIX = "refs/heads/intake/dot/resume-verified-"
RETIREMENTS = tuple(
    (INTAKE_PREFIX + lane, source, destination, tip)
    for lane, source, destination, tip in (
        ("experimental-release-ack", "a952d00c8a66b30a5b43598b48de652f77173bd7", EXPERIMENT_REF, EXPERIMENT),
        ("lab11-experimental-media", "a5be8f0460dff844df76bf08e4f43fd040af023c", EXPERIMENT_REF, EXPERIMENT),
        ("lab11-post-freeze", "a4d83d759dc08e26ffe344c49f92818725aeeea4", "refs/heads/develop", DEVELOP),
        ("lab11-product-cut", "ad16176ed9c8cb13745e701919df6deb856ab41c", "refs/heads/develop", DEVELOP),
        ("lab-policy", "a8160467532cc8f1a17169a7d58b60db2a959320", "refs/heads/develop", DEVELOP),
        ("lab-policy-result-doc", "ab7063642c6b9703a1ad8d205ddedae834c015dd", "refs/heads/develop", DEVELOP),
        ("sprint-goal", "acc400df1e40ef85bacb31871b0c4f25c4cbb41a", "refs/heads/develop", DEVELOP),
    )
)


def require(condition, message):
    if not condition:
        raise ValueError(message)


def validate_merge(git, head):
    """Sólo los dos padres originales, ordenados, y su árbol de merge limpio."""
    require(exact_oid(head) and git("cat-file", "-t", head) == "commit",
            "Expected exact recovery commit")
    require(git("rev-list", "--parents", "-n", "1", WORKFLOW)
            == f"{WORKFLOW} {ORIGINAL}", "Original workflow parent differs")
    git("merge-base", "--is-ancestor", PREREQUISITE, WORKFLOW)
    require(git("rev-list", "--parents", "-n", "1", head)
            == f"{head} {EXPERIMENT} {WORKFLOW}", "Recovery merge parents differ")
    expected = git("merge-tree", "--write-tree", EXPERIMENT, WORKFLOW)
    require(exact_oid(expected) and git("rev-parse", head + "^{tree}") == expected,
            "Recovery merge tree differs")


def validate_retirement(git, ref, source, destination, reviewed_tip):
    """No extiende la autorización a otras ramas, aunque parezcan redundantes."""
    require((ref, source, destination, reviewed_tip) in RETIREMENTS, "Ref was not selected for retirement")
    require(remote_tip(git, ref) == source, "Retirement ref changed")
    require(remote_tip(git, destination) == reviewed_tip, "Retirement destination changed")
    git("merge-base", "--is-ancestor", source, reviewed_tip)


def validate_target(git, head):
    require(remote_tip(git, EXPERIMENT_REF) == EXPERIMENT, "Experimental anchor changed")
    require(remote_tip(git, TARGET) in (ZERO, head), "Recovery work branch already differs")
    validate_merge(git, head)


def verify_recovery_push(root, source, head, destination, upstream):
    """G02 repite todos los controles para una única creación no forzada."""
    require(destination == TARGET.encode() and upstream == ZERO.encode()
            and source in (destination, head) and head != ZERO.encode(),
            "Recovery permits only the selected new work branch")
    git, options = publication_commands(root)
    clean_head(git, git("rev-parse", "HEAD"))
    oid = head.decode("ascii")
    validate_target(git, oid)
    require(remote_tip(git, TARGET) == ZERO, "Recovery destination changed")
    verify_flow_range(git, options, EXPERIMENT, oid)


def snapshot_bundle(bundle, target):
    require(bundle.is_absolute() and bundle.resolve(strict=True) == bundle and bundle.is_file(),
            "Expected an absolute direct regular bundle")
    digest = sha256()
    size = 0
    with bundle.open("rb") as source, target.open("xb") as stream:
        while True:
            raw = source.read(65536)
            if not raw:
                break
            size += len(raw)
            require(size <= 32 * 1024 * 1024, "Recovery bundle exceeds size limit")
            digest.update(raw)
            stream.write(raw)
    require(digest.hexdigest() == BUNDLE_SHA256, "Recovery bundle SHA-256 differs")


def prepare(root, git, options, bundle):
    """Importa objetos exactos, sin modificar el checkout ni referencias remotas."""
    require(remote_tip(git, EXPERIMENT_REF) == EXPERIMENT, "Experimental anchor changed")
    git("fetch", "--no-tags", "--no-recurse-submodules", "origin", EXPERIMENT_REF)
    require(git("rev-parse", "FETCH_HEAD") == EXPERIMENT, "Fetched experimental anchor differs")
    with tempfile.TemporaryDirectory(prefix="xpr-workflow-recovery-") as directory:
        snapshot = Path(directory) / "payload.bundle"
        snapshot_bundle(bundle, snapshot)
        require(git("bundle", "list-heads", str(snapshot)) == f"{WORKFLOW} {TARGET}",
                "Recovery bundle advertises unexpected reference")
        git("bundle", "verify", str(snapshot))
        git("bundle", "unbundle", str(snapshot))
    require(git("rev-list", "--parents", "-n", "1", WORKFLOW) == f"{WORKFLOW} {ORIGINAL}",
            "Original workflow parent differs")
    verify_flow_range(git, options, PREREQUISITE, WORKFLOW)
    previous = remote_tip(git, TARGET)
    if previous != ZERO:
        validate_target(git, previous)
        verify_flow_range(git, options, EXPERIMENT, previous)
        return previous
    tree = git("merge-tree", "--write-tree", EXPERIMENT, WORKFLOW)
    require(exact_oid(tree), "Recovery merge requires manual conflict resolution")
    env = dict(options["env"], GIT_AUTHOR_NAME="Nestor Monroy",
               GIT_AUTHOR_EMAIL="46802445+NestorMonroy@users.noreply.github.com",
               GIT_COMMITTER_NAME="jcg-admin",
               GIT_COMMITTER_EMAIL="169318663+jcg-admin@users.noreply.github.com")
    merge = subprocess.check_output(
        ["git", "-c", "commit.gpgsign=false", "commit-tree", tree, "-p", EXPERIMENT, "-p", WORKFLOW,
         "-m", "Recover original experimental workflow",
         "-m", "Preserve both published and recovered histories without rewriting."],
        cwd=root, env=env, text=True).strip()
    validate_target(git, merge)
    verify_flow_range(git, options, EXPERIMENT, merge)
    return merge


def apply(root, git, options, head):
    """Usa el gestor existente, con dry-run obligatorio y el hook G02 vigente."""
    validate_target(git, head)
    if remote_tip(git, TARGET) == head:
        return
    verify_flow_range(git, options, EXPERIMENT, head)
    env = dict(options["env"], XPR_BRANCH_FLOW="workflow-recovery")
    args = ["git", "-c", "push.followTags=false", "-c", "push.recurseSubmodules=no",
            "push", "--porcelain"]
    tail = ["origin", head + ":" + TARGET]
    subprocess.run(args + ["--dry-run"] + tail, cwd=root, env=env, check=True)
    require(remote_tip(git, TARGET) == ZERO and remote_tip(git, EXPERIMENT_REF) == EXPERIMENT,
            "Reference changed after dry-run")
    subprocess.run(args + tail, cwd=root, env=env, check=True)
    require(remote_tip(git, TARGET) == head, "Recovery reference not confirmed")


def main():
    from publication import audit

    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="action", required=True)
    commands.add_parser("prepare").add_argument("bundle", type=Path)
    commands.add_parser("apply").add_argument("head")
    commands.add_parser("retirement-plan")
    args = parser.parse_args()
    for name in ("GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE", "GIT_OBJECT_DIRECTORY",
                 "GIT_ALTERNATE_OBJECT_DIRECTORIES", "GIT_COMMON_DIR", "GIT_NAMESPACE",
                 "GIT_QUARANTINE_PATH", "GIT_CONFIG_COUNT", "GIT_CONFIG_PARAMETERS"):
        os.environ.pop(name, None)
    os.environ.update(GIT_NO_REPLACE_OBJECTS="1", GIT_NO_LAZY_FETCH="1", GIT_TERMINAL_PROMPT="0")
    audit()
    root = Path.cwd()
    git, options = publication_commands(root)
    try:
        clean_head(git, git("rev-parse", "HEAD"))
        if args.action == "prepare":
            print(prepare(root, git, options, args.bundle))
        elif args.action == "apply":
            apply(root, git, options, args.head)
            print("PUBLISHED_WORK_BRANCH; PR and hosted CI required")
        else:
            for row in RETIREMENTS:
                validate_retirement(git, *row)
            print(json.dumps(RETIREMENTS, indent=2))
    except (ValueError, OSError, subprocess.SubprocessError) as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()

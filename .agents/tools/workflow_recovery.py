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
ORIGINAL_FIRST = "a952d00c8a66b30a5b43598b48de652f77173bd7"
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


def expected_tree(git, anchor, options=None):
    """Resuelve únicamente el conflicto documental de adiciones independientes."""
    try:
        return git("merge-tree", "--write-tree", anchor, WORKFLOW)
    except subprocess.CalledProcessError as error:
        require(error.returncode == 1 and options is not None and isinstance(error.stdout, str),
                "Recovery merge requires manual conflict resolution")
        lines = error.stdout.splitlines()
        document = "doc/architecture/media.rst"
        records = [line for line in lines[1:] if "\t" in line]
        stages = [line.split("\t", 1) for line in records]
        require(exact_oid(lines[0]) and len(stages) == 3
                and all(path == document for _, path in stages)
                and {meta.split()[-1] for meta, _ in stages} == {"1", "2", "3"},
                "Only the reviewed append-only document conflict can be resolved")
        common = git("merge-base", "--all", anchor, WORKFLOW)
        require(common == ORIGINAL_FIRST, "Unexpected common base for document resolution")
        base, current, recovered = (git("cat-file", "blob", f"{oid}:{document}", raw=True)
                                    for oid in (common, anchor, WORKFLOW))
        merged = merge_document(base, current, recovered)
        with tempfile.TemporaryDirectory(prefix="xpr-workflow-index-") as directory:
            env = dict(options["env"], GIT_INDEX_FILE=str(Path(directory) / "index"))
            command_options = dict(cwd=options["cwd"], env=env, check=True, capture_output=True)
            oid = subprocess.run(["git", "hash-object", "-w", "--stdin"], input=merged,
                                 **command_options).stdout.decode().strip()
            subprocess.run(["git", "read-tree", lines[0]], **command_options)
            subprocess.run(["git", "update-index", "--cacheinfo", f"100644,{oid},{document}"],
                           **command_options)
            return subprocess.run(["git", "write-tree"], **command_options).stdout.decode().strip()


def merge_document(base, current, recovered):
    """Conserva ambos sufijos, sin inferir una resolución de contenido editado."""
    require(current.startswith(base) and recovered.startswith(base)
            and current != base and recovered != base
            and recovered[len(base):] not in current,
            "Document conflict is not two independent append-only additions")
    return current + recovered[len(base):]


def validate_anchor(git, anchor):
    require(exact_oid(anchor) and git("cat-file", "-t", anchor) == "commit",
            "Expected exact reviewed experimental anchor")
    git("merge-base", "--is-ancestor", EXPERIMENT, anchor)


def validate_original(git):
    require(git("rev-list", "--parents", "-n", "1", WORKFLOW)
            == f"{WORKFLOW} {ORIGINAL_FIRST} {ORIGINAL}", "Original workflow parents differ")
    git("merge-base", "--is-ancestor", PREREQUISITE, WORKFLOW)


def validate_merge(git, head, options=None):
    """Sólo padres ordenados y árbol calculado por la resolución revisada."""
    require(exact_oid(head) and git("cat-file", "-t", head) == "commit",
            "Expected exact recovery commit")
    validate_original(git)
    parents = git("rev-list", "--parents", "-n", "1", head).split()
    require(len(parents) == 3 and parents[0] == head and parents[2] == WORKFLOW,
            "Recovery merge parents differ")
    anchor = parents[1]
    validate_anchor(git, anchor)
    tree = expected_tree(git, anchor, options)
    require(exact_oid(tree) and git("rev-parse", head + "^{tree}") == tree,
            "Recovery merge tree differs")
    return anchor


def validate_retirement(git, ref, source, destination, reviewed_tip):
    """No extiende la autorización a otras ramas, aunque parezcan redundantes."""
    require((ref, source, destination, reviewed_tip) in RETIREMENTS, "Ref was not selected for retirement")
    actual = remote_tip(git, ref)
    require(actual in (source, ZERO), "Retirement ref changed")
    tip = remote_tip(git, destination)
    require(exact_oid(tip), "Retirement destination unavailable")
    git("merge-base", "--is-ancestor", reviewed_tip, tip)
    git("merge-base", "--is-ancestor", source, tip)
    return "ALREADY_RETIRED" if actual == ZERO else "READY"


def validate_target(git, head, options=None):
    anchor = validate_merge(git, head, options)
    require(remote_tip(git, EXPERIMENT_REF) == anchor, "Experimental anchor changed")
    require(remote_tip(git, TARGET) in (ZERO, head), "Recovery work branch already differs")
    return anchor


def verify_recovery_push(root, source, head, destination, upstream):
    """G02 repite todos los controles para una única creación no forzada."""
    require(destination == TARGET.encode() and upstream == ZERO.encode()
            and source in (destination, head) and head != ZERO.encode(),
            "Recovery permits only the selected new work branch")
    git, options = publication_commands(root)
    clean_head(git, git("rev-parse", "HEAD"))
    oid = head.decode("ascii")
    anchor = validate_target(git, oid, options)
    require(remote_tip(git, TARGET) == ZERO, "Recovery destination changed")
    verify_flow_range(git, options, anchor, oid)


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


def prepare(root, git, options, bundle, anchor):
    """Importa objetos exactos, sin modificar el checkout ni referencias remotas."""
    require(exact_oid(anchor) and remote_tip(git, EXPERIMENT_REF) == anchor, "Experimental anchor changed")
    git("fetch", "--no-tags", "--no-recurse-submodules", "origin", EXPERIMENT_REF)
    require(git("rev-parse", "FETCH_HEAD") == anchor, "Fetched experimental anchor differs")
    validate_anchor(git, anchor)
    with tempfile.TemporaryDirectory(prefix="xpr-workflow-recovery-") as directory:
        snapshot = Path(directory) / "payload.bundle"
        snapshot_bundle(bundle, snapshot)
        require(git("bundle", "list-heads", str(snapshot)) == f"{WORKFLOW} {TARGET}",
                "Recovery bundle advertises unexpected reference")
        git("bundle", "verify", str(snapshot))
        git("bundle", "unbundle", str(snapshot))
    validate_original(git)
    verify_flow_range(git, options, PREREQUISITE, WORKFLOW)
    previous = remote_tip(git, TARGET)
    if previous != ZERO:
        # Un runner nuevo puede no tener todavía este objeto. No se hace checkout.
        git("fetch", "--no-tags", "--no-recurse-submodules", "origin", TARGET)
        require(git("rev-parse", "FETCH_HEAD") == previous, "Recovery target changed while fetching")
        require(validate_target(git, previous, options) == anchor, "Existing recovery anchor differs")
        verify_flow_range(git, options, anchor, previous)
        return previous
    tree = expected_tree(git, anchor, options)
    require(exact_oid(tree), "Recovery merge requires manual conflict resolution")
    env = dict(options["env"], GIT_AUTHOR_NAME="Nestor Monroy",
               GIT_AUTHOR_EMAIL="46802445+NestorMonroy@users.noreply.github.com",
               GIT_COMMITTER_NAME="jcg-admin",
               GIT_COMMITTER_EMAIL="169318663+jcg-admin@users.noreply.github.com")
    merge = subprocess.check_output(
        ["git", "-c", "commit.gpgsign=false", "commit-tree", tree, "-p", anchor, "-p", WORKFLOW,
         "-m", "Recover original experimental workflow",
         "-m", "Preserve both published and recovered histories without rewriting."],
        cwd=root, env=env, text=True).strip()
    validate_target(git, merge, options)
    verify_flow_range(git, options, anchor, merge)
    return merge


def apply(root, git, options, head):
    """Usa el gestor existente, con dry-run obligatorio y el hook G02 vigente."""
    anchor = validate_target(git, head, options)
    if remote_tip(git, TARGET) == head:
        return
    verify_flow_range(git, options, anchor, head)
    env = dict(options["env"], XPR_BRANCH_FLOW="workflow-recovery")
    args = ["git", "-c", "push.followTags=false", "-c", "push.recurseSubmodules=no",
            "push", "--porcelain"]
    tail = ["origin", head + ":" + TARGET]
    subprocess.run(args + ["--dry-run"] + tail, cwd=root, env=env, check=True)
    require(remote_tip(git, TARGET) == ZERO and remote_tip(git, EXPERIMENT_REF) == anchor,
            "Reference changed after dry-run")
    subprocess.run(args + tail, cwd=root, env=env, check=True)
    require(remote_tip(git, TARGET) == head, "Recovery reference not confirmed")


def main():
    from publication import audit

    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="action", required=True)
    preparation = commands.add_parser("prepare")
    preparation.add_argument("bundle", type=Path)
    preparation.add_argument("--experimental-anchor", required=True)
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
            print(prepare(root, git, options, args.bundle, args.experimental_anchor))
        elif args.action == "apply":
            apply(root, git, options, args.head)
            print("PUBLISHED_WORK_BRANCH; PR and hosted CI required")
        else:
            result = [{"ref": row[0], "oid": row[1], "destination": row[2],
                       "reviewed_tip": row[3], "status": validate_retirement(git, *row)}
                      for row in RETIREMENTS]
            print(json.dumps(result, indent=2))
    except (ValueError, OSError, subprocess.SubprocessError) as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()

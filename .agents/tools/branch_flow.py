"""Admite el flujo de ramas explícito, sin sustituir G01 ni G02."""

import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import sys

import integrate_bundles_publish as publication_range
from github_rest import REPO, github_api

# Corte de admisión registrado; los nombres históricos no son autoridad.
BOOTSTRAP_BASE = "98a92972d45d6b61147c30afd58fcdc67669dd9d"
DEVELOP = "refs/heads/develop"
TEST = "refs/heads/test"
WORKFLOW_CONTROLLER = "refs/heads/ci/workflow-publication"
ZERO = "0" * 40
WORK_REF = re.compile(
    r"refs/heads/(?:feature|fix|refactor|docs|qa|release)/[a-z0-9]+(?:[._-][a-z0-9]+)*"
)
OID = re.compile(r"[0-9a-f]{40}")
PRIVATE_PATH = re.compile(
    r"(^|/)(private-references|private-custody|lab-private|\.env)(/|$)"
    r"|(^|/)\.env\.(?!example$)[^/]+$|\.(?:pem|pfx|p12|key)$",
    re.IGNORECASE,
)


def allowed_ref(ref):
    return ref in {DEVELOP, TEST, WORKFLOW_CONTROLLER} or WORK_REF.fullmatch(ref) is not None


def require(condition, detail):
    if not condition:
        raise ValueError(detail)


def exact_oid(oid):
    return OID.fullmatch(oid) is not None and oid != ZERO


def remote_tip(git, ref):
    """Distingue una referencia ausente de una consulta fallida."""
    raw = git("ls-remote", "origin", ref)
    if not raw:
        return ZERO
    match = re.fullmatch(r"([0-9a-f]{40})\t" + re.escape(ref), raw)
    require(match is not None and exact_oid(match[1]), "Unexpected remote reference")
    return match[1]


def local_commit(git, oid):
    require(exact_oid(oid), "Expected an exact commit ID")
    require(git("cat-file", "-t", oid) == "commit", "Expected a local commit object")


def clean_head(git, head):
    local_commit(git, head)
    require(git("rev-parse", "--verify", "HEAD") == head,
            "The requested commit is not checked out")
    require(git("rev-parse", "--is-shallow-repository") == "false",
            "A complete checkout is required")
    require(not git("status", "--porcelain=v1", "--untracked-files=all"),
            "A clean checkout is required")


def hosted_develop_pass(head):
    """Usa el último run del workflow exacto y del push exacto de develop."""
    require(exact_oid(head), "Expected an exact develop commit ID")
    endpoint = (
        "/actions/workflows/verify.yml/runs"
        f"?branch=develop&event=push&head_sha={head}&per_page=1"
    )
    runs = github_api(endpoint)["workflow_runs"]
    require(isinstance(runs, list), "Unexpected hosted workflow response")
    require(len(runs) == 1, "No hosted develop verification for this commit")
    run = runs[0]
    require(run["head_sha"] == head and run["head_branch"] == "develop"
            and run["event"] == "push" and run["status"] == "completed"
            and run["conclusion"] == "success"
            and run["path"] == ".github/workflows/verify.yml"
            and run["head_repository"]["full_name"] == REPO,
            "Hosted develop verification is not successful for this commit")


def verify_anchor(git, head):
    """Exige el objeto ancla exacto y su ascendencia, sin una ref remota."""
    local_commit(git, BOOTSTRAP_BASE)
    git("merge-base", "--is-ancestor", BOOTSTRAP_BASE, head)


def flow_base(git, destination, head, upstream, hosted=hosted_develop_pass):
    """Valida el destino y el origen exactos, sin actualizar referencias."""
    require(allowed_ref(destination), "Destination is not an admitted flow branch")
    clean_head(git, head)
    verify_anchor(git, head)
    require(remote_tip(git, destination) == upstream,
            "The destination changed; recompute the plan")
    require(destination != WORKFLOW_CONTROLLER or upstream == ZERO,
            "Trusted workflow controller permits initial publication only")
    require(destination != DEVELOP or upstream == ZERO,
            "Update develop through an approved pull request")
    if upstream != ZERO:
        local_commit(git, upstream)
        git("merge-base", "--is-ancestor", upstream, head)
    if destination == DEVELOP:
        base = BOOTSTRAP_BASE
    else:
        develop = remote_tip(git, DEVELOP)
        local_commit(git, develop)
        git("merge-base", "--is-ancestor", BOOTSTRAP_BASE, develop)
        if destination == TEST:
            require(head == develop, "Test must receive the exact published develop tip")
            hosted(head)
        elif upstream == ZERO:
            # Un encargo nuevo empieza en la punta pública actual de develop.
            git("merge-base", "--is-ancestor", develop, head)
        base = (develop if WORK_REF.fullmatch(destination) or destination == WORKFLOW_CONTROLLER else BOOTSTRAP_BASE
                ) if upstream == ZERO else upstream
    require(base != head, "No new commit to publish")
    return base


def verify_flow_range(git, options, base, head):
    """Extiende G02 para impedir que referencias de trabajo lleven custodia."""
    for line in git("log", "--format=%H %P", "--no-show-signature",
                    base + ".." + head).splitlines():
        commit, *parents = line.split()
        for parent in parents or [None]:
            for path, *_ in publication_range.publication_changes(git, commit, parent):
                require(not PRIVATE_PATH.search(path), f"Private path in flow: {path!r}")
    publication_range.verify_publication_range(git, options, base, head)


def verify_flow_push(root, source, head, destination, upstream):
    """Repite los controles en el hook, incluido el SHA previo anunciado."""
    require(os.environ.get("XPR_BRANCH_FLOW") == "apply",
            "Use the explicit branch flow entry point")
    require(source in {destination, head} and head != ZERO.encode(),
            "Expected one exact source and one branch update")
    source_oid, target, previous = (head.decode("ascii"), destination.decode("ascii"),
                                    upstream.decode("ascii"))
    require(os.environ.get("XPR_FLOW_EXPECTED") == previous,
            "The advertised destination differs from the approved plan")
    git, options = publication_range.publication_commands(root)
    base = flow_base(git, target, source_oid, previous)
    verify_flow_range(git, options, base, source_oid)
    clean_head(git, source_oid)
    require(remote_tip(git, target) == previous, "Destination changed during verification")
    verify_anchor(git, source_oid)
    if target == TEST:
        require(remote_tip(git, DEVELOP) == source_oid,
                "Develop changed during verification")


def main():
    """Puntos de entrada para la receta POSIX; jamás publica ramas directamente."""
    from publication import audit

    parser = argparse.ArgumentParser()
    commands = parser.add_subparsers(dest="action", required=True)
    commands.add_parser("anchor")
    for action in ("plan", "confirm", "pr"):
        command = commands.add_parser(action)
        command.add_argument("branch")
        command.add_argument("head")
        if action == "pr":
            command.add_argument("title")
    args = parser.parse_args()
    if args.action == "anchor":
        print(BOOTSTRAP_BASE)
        return
    audit()
    root = Path.cwd()
    git, options = publication_range.publication_commands(root)
    ref = "refs/heads/" + args.branch
    require(allowed_ref(ref), "Destination is not an admitted flow branch")
    clean_head(git, args.head)
    verify_anchor(git, args.head)
    if args.action == "confirm":
        require(remote_tip(git, ref) == args.head, "Publication not confirmed")
        print(args.head)
        return
    if args.action == "pr":
        require(WORK_REF.fullmatch(ref), "Only work branches may open PRs to develop")
        require(remote_tip(git, ref) == args.head, "Publish the exact work branch first")
        develop = remote_tip(git, DEVELOP)
        local_commit(git, develop)
        git("merge-base", "--is-ancestor", BOOTSTRAP_BASE, develop)
        git("merge-base", "--is-ancestor", BOOTSTRAP_BASE, args.head)
        require(develop != args.head, "No change to review")
        pull_request = github_api("/pulls", {
            "base": "develop", "head": args.branch, "title": args.title,
            "body": f"Review exact commit {args.head}. No release authorization.",
        })
        print(json.dumps(pull_request))
        return
    previous = remote_tip(git, ref)
    base = flow_base(git, ref, args.head, previous)
    verify_flow_range(git, options, base, args.head)
    print(base, previous)


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, KeyError, subprocess.CalledProcessError) as error:
        raise SystemExit(f"Branch flow denied: {error}") from error

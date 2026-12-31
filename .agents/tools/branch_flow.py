"""Admite el flujo de ramas explícito, sin sustituir G01 ni G02."""

import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import sys

import integrate_bundles_publish as publication_range
from github_rest import DEVELOP_RULESET, REPO, github_api, require_hosted_merge_defaults

# Corte de admisión registrado; los nombres históricos no son autoridad.
BOOTSTRAP_BASE = "98a92972d45d6b61147c30afd58fcdc67669dd9d"
DEVELOP = "refs/heads/develop"
EXPERIMENTAL = "refs/heads/feature/experimental-media-engine"
TEST = "refs/heads/test"
WORKFLOW_CONTROLLER = "refs/heads/ci/workflow-publication"
ZERO = "0" * 40
WORK_REF = re.compile(
    r"refs/heads/(?:feature|fix|refactor|docs|qa|release)/[a-z0-9]+(?:[._-][a-z0-9]+)*"
)
EXPERIMENTAL_WORK_REF = re.compile(
    r"refs/heads/(?:feature|fix|refactor|docs|qa)/experimental-[a-z0-9]+(?:[._-][a-z0-9]+)*"
)
ORDINARY_WORK_REF = re.compile(
    r"refs/heads/(?:feature|fix|refactor|docs|qa)/[a-z0-9]+(?:[._-][a-z0-9]+)*"
)
# Exige revisión separada de control Git/CI, custodia y el carril experimental.
# No bloquea las pruebas funcionales del producto ni toda la documentación.
ORDINARY_SENSITIVE_PATH = re.compile(
    r"^(?:\.agents/|\.github/|\.githooks/|build/|tests/(?:ci|toolchain)/|"
    r"research/(?:media/|evidence/|runs/|checksums\.sha256$)|doc/standards/|"
    r"doc/project-management/|doc/engineering/ci-cd\.rst$|"
    r"doc/quality/(?:quality-detail|qualification-register)\.rst$|"
    r"(?:AGENTS\.md|\.gitmodules|\.gitattributes|\.gitignore|"
    r"\.python-version|global\.json|pyproject\.toml|uv\.lock)$)",
    re.IGNORECASE,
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


def work_target(ref):
    """Selecciona explícitamente la línea de integración del encargo."""
    if ref != EXPERIMENTAL and EXPERIMENTAL_WORK_REF.fullmatch(ref):
        return EXPERIMENTAL
    return DEVELOP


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
    require(destination != EXPERIMENTAL,
            "Update the experimental line through an approved pull request")
    if upstream != ZERO:
        local_commit(git, upstream)
        git("merge-base", "--is-ancestor", upstream, head)
    if destination == DEVELOP:
        base = BOOTSTRAP_BASE
    else:
        target = DEVELOP if destination == TEST else work_target(destination)
        target_tip = remote_tip(git, target)
        local_commit(git, target_tip)
        git("merge-base", "--is-ancestor", BOOTSTRAP_BASE, target_tip)
        if destination == TEST:
            require(head == target_tip, "Test must receive the exact published develop tip")
            hosted(head)
        elif upstream == ZERO:
            # Cada encargo nuevo parte de la línea pública que le corresponde.
            git("merge-base", "--is-ancestor", target_tip, head)
        if upstream != ZERO:
            base = upstream
        else:
            base = BOOTSTRAP_BASE if destination == TEST else target_tip
    require(base != head, "No new commit to publish")
    return base



def open_work_pr(git, ref, branch, head, title, api=github_api):
    """Abre un PR únicamente contra la línea asignada al encargo."""
    require(WORK_REF.fullmatch(ref), "Only work branches may open PRs")
    require(ref != EXPERIMENTAL, "The experimental line is a PR target")
    require(remote_tip(git, ref) == head, "Publish the exact work branch first")
    target = work_target(ref)
    target_tip = remote_tip(git, target)
    local_commit(git, target_tip)
    git("merge-base", "--is-ancestor", BOOTSTRAP_BASE, target_tip)
    git("merge-base", "--is-ancestor", target_tip, head)
    require(target_tip != head, "No change to review")
    return api("/pulls", {
        "base": target.removeprefix("refs/heads/"), "head": branch, "title": title,
        "body": f"Review exact commit {head}. No release authorization.",
    })


def verify_flow_range(git, options, base, head, *, ordinary=False):
    """Extiende G02 para impedir que referencias de trabajo lleven custodia."""
    for line in git("log", "--format=%H %P", "--no-show-signature",
                    base + ".." + head).splitlines():
        commit, *parents = line.split()
        for parent in parents or [None]:
            for path, *_ in publication_range.publication_changes(git, commit, parent):
                require(not PRIVATE_PATH.search(path), f"Private path in flow: {path!r}")
                if ordinary:
                    require(not (ORDINARY_SENSITIVE_PATH.search(path)
                                or publication_range.RESTRICTED.search(path)),
                            "Ordinary PR requires separate scope review")
    publication_range.verify_publication_range(git, options, base, head)


def verify_ordinary_policy(api, *, automatic=False, actor_scoped=False):
    """Comprueba la protección observada, no concede autorización de merge."""
    settings = api("")
    require(settings.get("full_name") == REPO and all(
        settings.get(key) is expected for key, expected in {
            "allow_auto_merge": True,
            "allow_merge_commit": True,
            "allow_squash_merge": False,
            "allow_rebase_merge": False,
            "delete_branch_on_merge": True,
        }.items()
    ), "Repository merge settings changed")
    require_hosted_merge_defaults(settings)
    ruleset = api(DEVELOP_RULESET)
    scoped = automatic or actor_scoped
    # GitHub omite bypass_actors a lectores sin permiso de configurar reglas.
    # Para escritura basta la prueba explícita de no-bypass del actor actual;
    # una lista global visible no vacía sigue excluida por política de XPR.
    bypass = ruleset.get("bypass_actors")
    no_bypass = (bypass == [] or (scoped and "bypass_actors" not in ruleset))
    if scoped:
        require(ruleset.get("current_user_can_bypass") == "never",
                "Integration actor bypass status is not verified")
    require(ruleset.get("id") == 30831070 and ruleset.get("enforcement") == "active"
            and ruleset.get("conditions") == {
                "ref_name": {"include": [DEVELOP], "exclude": []}}
            and no_bypass, "Develop policy changed")
    rules = ruleset["rules"]
    require(isinstance(rules, list), "Invalid develop rule list")
    pull = [rule["parameters"] for rule in rules if rule["type"] == "pull_request"]
    checks = [rule["parameters"] for rule in rules
              if rule["type"] == "required_status_checks"]
    require(len(pull) == len(checks) == 1
            and pull[0].get("allowed_merge_methods") == ["merge"]
            and pull[0].get("required_review_thread_resolution") is True
            and checks[0].get("strict_required_status_checks_policy") is True
            and {"context": "verify", "integration_id": 15368}
            in checks[0].get("required_status_checks", []),
            "Develop PR requirements changed")
    if automatic:
        count = pull[0].get("required_approving_review_count")
        require(ruleset.get("target") == "branch"
                and ruleset.get("source_type") == "Repository"
                and ruleset.get("source") == REPO
                and ruleset.get("current_user_can_bypass") == "never"
                and type(count) is int and count >= 1
                and pull[0].get("dismiss_stale_reviews_on_push") is True
                and pull[0].get("require_last_push_approval") is True,
                "Automatic integration requires independent, stale-dismissing, "
                "last-push approval with no bypass")


def ordinary_pr_identity(pr, number, branch, head, base=None):
    """Comprueba los datos de identidad incluidos en la lectura del PR."""
    require(type(pr.get("number")) is int and pr["number"] == number,
            "Expected exact PR number")
    for side, ref, oid in (("head", branch, head), ("base", "develop", base)):
        identity = pr.get(side)
        require(isinstance(identity, dict) and isinstance(identity.get("repo"), dict)
                and identity.get("ref") == ref and (oid is None or identity.get("sha") == oid)
                and identity["repo"].get("full_name") == REPO,
                "PR repository, base or head differs from the reviewed identity")


def ordinary_pr_state(pr, number, branch, head, base):
    """Rechaza estados y destinos ambiguos antes de recomendar cualquier acción."""
    ordinary_pr_identity(pr, number, branch, head, base)
    require(pr.get("state") == "open" and pr.get("draft") is False,
            "Expected the open, non-draft PR")
    enrollment = pr["auto_merge"]
    require(enrollment is None or isinstance(enrollment, dict),
            "Unexpected auto-merge state")
    return enrollment, pr.get("mergeable_state"), pr.get("mergeable")


def ordinary_pr_hosted_head(api, branch, head):
    """Consulta el head de CI; no afirma asociación exclusiva con el PR."""
    endpoint = (
        "/actions/workflows/verify.yml/runs"
        f"?event=pull_request&head_sha={head}&per_page=1"
    )
    runs = api(endpoint)["workflow_runs"]
    require(isinstance(runs, list) and len(runs) <= 1,
            "Unexpected hosted review verification response")
    if not runs:
        return "NOT_RUN", None
    run = runs[0]
    require(run["head_sha"] == head and run["head_branch"] == branch
            and run["event"] == "pull_request"
            and run["path"] == ".github/workflows/verify.yml"
            and run["head_repository"]["full_name"] == REPO,
            "Hosted review verification identity mismatch")
    identifier = run["id"]
    require(type(identifier) is int and identifier > 0, "Invalid hosted run ID")
    if run["status"] != "completed":
        return "PENDING", identifier
    if run["conclusion"] != "success":
        return "NON_SUCCESS", identifier
    return "HEAD_PASS", identifier


def ordinary_pr_ref(number, branch):
    require(type(number) is int and number > 0, "Expected a positive PR number")
    ref = "refs/heads/" + branch
    require(ORDINARY_WORK_REF.fullmatch(ref)
            and not re.search(r"/experimental(?:$|[._-])", branch),
            "Expected an ordinary PR work branch")
    return ref


def audit_ordinary_pr(git, options, number, branch, head, base, api=github_api,
                      *, actor_scoped=False):
    """Plan de solo lectura; no inscribe auto-merge ni modifica referencias."""
    ref = ordinary_pr_ref(number, branch)
    require(exact_oid(base) and base != head, "Expected distinct exact base and head")
    clean_head(git, head)
    verify_anchor(git, head)
    local_commit(git, base)
    git("merge-base", "--is-ancestor", base, head)
    require(remote_tip(git, ref) == head and remote_tip(git, DEVELOP) == base,
            "Reviewed remote identity changed")
    verify_ordinary_policy(api, actor_scoped=actor_scoped)
    endpoint = f"/pulls/{number}"
    initial_state = ordinary_pr_state(api(endpoint), number, branch, head, base)
    verify_flow_range(git, options, base, head, ordinary=True)
    verification, run = ordinary_pr_hosted_head(api, branch, head)
    final_state = ordinary_pr_state(api(endpoint), number, branch, head, base)
    require(final_state == initial_state, "PR state changed during audit")
    verify_ordinary_policy(api, actor_scoped=actor_scoped)
    clean_head(git, head)
    require(remote_tip(git, ref) == head and remote_tip(git, DEVELOP) == base,
            "Reviewed remote identity changed during audit")
    enrollment, merge_state, mergeable = final_state
    if enrollment is not None:
        disposition = "REVIEW_EXISTING_ENROLLMENT"
    elif verification != "HEAD_PASS":
        disposition = "WAIT_FOR_HOSTED_VERIFICATION"
    elif merge_state != "clean" or mergeable is not True:
        disposition = "WAIT_FOR_GITHUB_REQUIREMENTS"
    else:
        disposition = "EXACT_HEAD_MERGE_AFTER_INDEPENDENT_REVIEW"
    # expectedHeadOid en la solicitud de auto-merge no acredita que
    # el head permanezca inmutable hasta que terminen todos los checks.
    return dict(number=number, branch=branch, expected_head=head, expected_base=base,
                merge_method="merge", hosted_verification=verification, hosted_run=run,
                disposition=disposition, independent_review_required=True,
                automatic_enrollment="BLOCKED_HEAD_IMMUTABILITY_UNVERIFIED",
                remote_write=False)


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
    review = commands.add_parser("pr-audit")
    review.add_argument("branch")
    review.add_argument("head")
    review.add_argument("base")
    review.add_argument("number", type=int)
    integrate = commands.add_parser("pr-merge")
    integrate.add_argument("branch")
    integrate.add_argument("head")
    integrate.add_argument("base")
    integrate.add_argument("number", type=int)
    integrate.add_argument("reviewer")
    integrate.add_argument("confinement_ruleset", type=int)
    integrate.add_argument("--apply", action="store_true")
    args = parser.parse_args()
    if args.action == "anchor":
        print(BOOTSTRAP_BASE)
        return
    root = Path.cwd()
    if args.action == "pr-merge":
        from ordinary_pr_merge import isolate_merge_git_environment

        isolate_merge_git_environment()
        # La credencial REST no se entrega a Git ni a Git Gate.
        token = os.environ.pop("XPR_GITHUB_TOKEN", None)
        try:
            audit()
            git, options = publication_range.publication_commands(root)
            require(Path(git("rev-parse", "--show-toplevel")).resolve() == root.resolve(),
                    "Integration repository differs from current root")
        finally:
            if token is not None:
                os.environ["XPR_GITHUB_TOKEN"] = token
    else:
        audit()
        git, options = publication_range.publication_commands(root)
    ref = "refs/heads/" + args.branch
    require(allowed_ref(ref), "Destination is not an admitted flow branch")
    clean_head(git, args.head)
    verify_anchor(git, args.head)
    if args.action == "pr-merge":
        from ordinary_pr_merge import integrate_ordinary_pr

        result = integrate_ordinary_pr(
            git, options, args.number, args.branch, args.head, args.base,
            args.reviewer, args.confinement_ruleset, apply=args.apply,
        )
        print(json.dumps(result))
        return
    if args.action == "pr-audit":
        print(json.dumps(audit_ordinary_pr(git, options, args.number,
                                            args.branch, args.head, args.base)))
        return
    if args.action == "confirm":
        require(remote_tip(git, ref) == args.head, "Publication not confirmed")
        print(args.head)
        return
    if args.action == "pr":
        print(json.dumps(open_work_pr(git, ref, args.branch, args.head, args.title)))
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

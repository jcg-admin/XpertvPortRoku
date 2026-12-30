"""Integra un head ordinario revisado sin inscribir auto-merge mutable."""

import os
import re
import subprocess
from urllib.parse import quote

import branch_flow as flow
from github_rest import REPO, github_api, github_authenticated_actor, github_merge_pr

LOGIN = re.compile(r"[A-Za-z0-9][A-Za-z0-9-]{0,38}(?:\[bot\])?")


def isolate_merge_git_environment():
    """No hereda reemplazos de objetos/config ni credenciales en Git."""
    for name in tuple(os.environ):
        if name.upper().startswith("GIT_"):
            del os.environ[name]
    os.environ.update(
        GIT_NO_REPLACE_OBJECTS="1", GIT_GRAFT_FILE=os.devnull,
        GIT_NO_LAZY_FETCH="1", GIT_OPTIONAL_LOCKS="0", GIT_TERMINAL_PROMPT="0",
        GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_SYSTEM=os.devnull,
        GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_COUNT="3",
        GIT_CONFIG_KEY_0="core.fsmonitor", GIT_CONFIG_VALUE_0="false",
        GIT_CONFIG_KEY_1="protocol.allow", GIT_CONFIG_VALUE_1="never",
        GIT_CONFIG_KEY_2="protocol.https.allow", GIT_CONFIG_VALUE_2="always",
    )


def clean_merge_head(git, head):
    flow.clean_head(git, head)
    entries = git("ls-files", "-v", "-z", raw=True).split(b"\0")
    flow.require(not any(entry[:1] == b"S" or entry[:1].islower()
                         for entry in entries if entry),
                 "Integration audit rejects hidden tracked index flags")


def verify_permanent_policy(api):
    rules = api("/rulesets/30762239")
    refs = rules.get("conditions", {}).get("ref_name", {})
    kinds = {item["type"] for item in rules.get("rules", [])}
    flow.require(rules.get("id") == 30762239 and rules.get("target") == "branch"
                 and rules.get("source_type") == "Repository" and rules.get("source") == REPO
                 and rules.get("enforcement") == "active"
                 and rules.get("current_user_can_bypass") == "never"
                 and ("bypass_actors" not in rules or rules["bypass_actors"] == [])
                 and set(refs.get("include", [])) == {
                     flow.DEVELOP, "refs/heads/test", "refs/heads/main"}
                 and refs.get("exclude") == [] and {"deletion", "non_fast_forward"} <= kinds,
                 "Permanent branch deletion and non-fast-forward protection not verified")


def verify_confinement(api, ruleset_id):
    """Exige restricción de actualización fuera de develop para este actor."""
    flow.require(type(ruleset_id) is int and ruleset_id > 0,
                 "Expected exact confinement ruleset ID")
    rules = api(f"/rulesets/{ruleset_id}")
    flow.require(rules.get("id") == ruleset_id and rules.get("target") == "branch"
                 and rules.get("source_type") == "Repository"
                 and rules.get("source") == REPO and rules.get("enforcement") == "active"
                 and rules.get("current_user_can_bypass") == "never"
                 and rules.get("conditions") == {
                     "ref_name": {"include": ["~ALL"], "exclude": [flow.DEVELOP]}},
                 "Integration actor must be confined to develop by an active ruleset")
    updates = [item["parameters"] for item in rules["rules"] if item["type"] == "update"]
    flow.require(len(updates) == 1
                 and updates[0].get("update_allows_fetch_and_merge") is False,
                 "Non-develop branch update restriction is not verified")


def actor_login(actor):
    login = actor.get("login")
    flow.require(isinstance(login, str) and LOGIN.fullmatch(login)
                 and type(actor.get("id")) is int and actor["id"] > 0,
                 "Authenticated integration actor is not identified")
    return login.casefold()


def review_id(api, number, reviewer, actor, author, head):
    """Exige el último veredicto decisivo del revisor independiente por SHA."""
    flow.require(isinstance(reviewer, str) and LOGIN.fullmatch(reviewer)
                 and isinstance(author, str) and LOGIN.fullmatch(author)
                 and reviewer.casefold() not in {actor_login(actor), author.casefold()},
                 "Independent reviewer must differ from PR author and merge actor")
    authority = api("/collaborators/" + quote(reviewer, safe="") + "/permission")
    flow.require(authority.get("permission") in {"admin", "maintain", "write"}
                 and authority.get("user", {}).get("login", "").casefold() == reviewer.casefold(),
                 "Independent reviewer repository write authority is unverified")
    selected = []
    for page in range(1, 11):
        rows = api(f"/pulls/{number}/reviews?per_page=100&page={page}")
        flow.require(isinstance(rows, list) and len(rows) <= 100, "Invalid PR reviews page")
        selected.extend(row for row in rows
                        if row.get("user", {}).get("login", "").casefold() == reviewer.casefold()
                        and row.get("state") in {"APPROVED", "CHANGES_REQUESTED", "DISMISSED"})
        if len(rows) < 100:
            break
    else:
        raise ValueError("Review population exceeds safe audit limit")
    flow.require(selected and all(type(row.get("id")) is int and row["id"] > 0
                                  for row in selected), "No decisive independent review")
    flow.require(len({row["id"] for row in selected}) == len(selected)
                 and all(isinstance(row.get("submitted_at"), str)
                         and re.fullmatch(r"[0-9]{4}-[0-9]{2}-[0-9]{2}T"
                                          r"[0-9]{2}:[0-9]{2}:[0-9]{2}Z",
                                          row["submitted_at"])
                         for row in selected), "Ambiguous independent review chronology")
    latest = max(selected, key=lambda row: (row["submitted_at"], row["id"]))
    flow.require(latest.get("state") == "APPROVED" and latest.get("commit_id") == head
                 and latest.get("author_association") in {"OWNER", "MEMBER", "COLLABORATOR"},
                 "Latest independent approval does not authorize the exact head")
    return latest["id"]


def verify_exact_ci(api, number, branch, head, base, expected_run):
    """Exige asociación PR/base/head y check verify del App fijado en ruleset."""
    status, run_id = flow.ordinary_pr_hosted_head(api, branch, head)
    flow.require(status == "HEAD_PASS" and run_id == expected_run,
                 "Exact hosted verification changed")
    run = api("/actions/workflows/verify.yml/runs"
              f"?event=pull_request&head_sha={head}&per_page=1")["workflow_runs"]
    flow.require(isinstance(run, list) and len(run) == 1, "Unexpected CI run population")
    run = run[0]
    flow.require(run.get("id") == run_id and run.get("head_sha") == head
                 and run.get("head_branch") == branch and run.get("event") == "pull_request"
                 and run.get("path") == ".github/workflows/verify.yml"
                 and run.get("head_repository", {}).get("full_name") == REPO
                 and run.get("status") == "completed" and run.get("conclusion") == "success",
                 "Exact hosted verification changed")
    associations = run.get("pull_requests")
    flow.require(isinstance(associations, list) and len(associations) == 1,
                 "Hosted verification lacks a unique PR association")
    link = associations[0]
    flow.require(link.get("number") == number and link.get("head", {}).get("sha") == head
                 and link.get("head", {}).get("ref") == branch
                 and link.get("base", {}).get("sha") == base
                 and link.get("base", {}).get("ref") == "develop",
                 "Hosted verification is not tied to the exact PR cut")
    suite = run.get("check_suite_id")
    flow.require(type(suite) is int and suite > 0, "Missing hosted check suite ID")
    response = api(f"/commits/{head}/check-runs?check_name=verify&filter=latest&per_page=100")
    checks = response.get("check_runs")
    flow.require(isinstance(checks, list) and response.get("total_count") == len(checks) == 1,
                 "Missing or ambiguous required verify check")
    check = checks[0]
    flow.require(check.get("name") == "verify" and check.get("head_sha") == head
                 and check.get("status") == "completed" and check.get("conclusion") == "success"
                 and check.get("app", {}).get("id") == 15368
                 and check.get("check_suite", {}).get("id") == suite,
                 "Required verification check differs from the reviewed run")
    return run_id


def merge_receipt(git, api, pr, number, branch, head, base, ref, disposition, response_sha=None):
    """Coteja resultado remoto, sin intentar revertir o repetir una escritura."""
    flow.ordinary_pr_identity(pr, number, branch, head)
    merged = pr.get("merge_commit_sha")
    flow.require(pr.get("state") == "closed" and pr.get("merged") is True
                 and isinstance(merged, str) and flow.exact_oid(merged)
                 and (response_sha is None or response_sha == merged),
                 "Merge not confirmed; do not retry without reconciling GitHub")
    commit = api("/git/commits/" + merged)
    parents = commit.get("parents")
    flow.require(commit.get("sha") == merged and isinstance(parents, list)
                 and len(parents) == 2 and parents[1].get("sha") == head
                 and commit.get("tree", {}).get("sha") == git("rev-parse", head + "^{tree}"),
                 "Merged genealogy or tree differs; stop without rollback")
    message = commit.get("message")
    expected_subject = f"Merge pull request #{number} from {REPO.split('/')[0]}/{branch}"
    flow.require(isinstance(message, str) and message.splitlines()[:1] == [expected_subject],
                 "Unexpected hosted merge subject; stop without rollback")
    actual_base = parents[0].get("sha")
    flow.require(isinstance(actual_base, str) and flow.exact_oid(actual_base),
                 "Unexpected merged first parent")
    if actual_base != base:
        # GitHub no ofrece CAS de base: strict sólo permite una base incluida en H.
        try:
            flow.local_commit(git, actual_base)
            git("merge-base", "--is-ancestor", base, actual_base)
            git("merge-base", "--is-ancestor", actual_base, head)
        except (ValueError, subprocess.CalledProcessError) as error:
            raise ValueError("Merged base differs outside reviewed head; stop without rollback") from error
    develop = flow.remote_tip(git, flow.DEVELOP)
    flow.require(flow.exact_oid(develop), "Develop reference is missing after merge")
    if develop != merged:
        compared = api("/compare/" + merged + "..." + develop)
        flow.require(compared.get("base_commit", {}).get("sha") == merged
                     and compared.get("merge_base_commit", {}).get("sha") == merged
                     and compared.get("status") == "ahead",
                     "Develop does not preserve the confirmed merge")
    observed = flow.remote_tip(git, ref)
    cleanup = ("NATIVE_RETIREMENT_CONFIRMED" if observed == flow.ZERO else
               "NATIVE_RETIREMENT_PENDING" if observed == head else "PRESERVE_CHANGED_BRANCH")
    return dict(disposition=disposition, number=number, branch=branch, merge=merged,
                head=head, reviewed_base=base, actual_base=actual_base,
                base_advanced_inside_reviewed_head=actual_base != base,
                develop=develop, tree=commit["tree"]["sha"], cleanup=cleanup,
                merge_method="merge", hosted_merge_subject=expected_subject,
                residual_work_branch=observed, remote_delete=False)


def integrate_ordinary_pr(git, options, number, branch, head, base, reviewer,
                          confinement_ruleset, *, apply=False, api=github_api,
                          actor_api=github_authenticated_actor, merge_api=github_merge_pr):
    """Plan por defecto; apply consume una aprobación exacta y hace un solo PUT."""
    ref = flow.ordinary_pr_ref(number, branch)
    flow.require(flow.exact_oid(base) and base != head, "Expected exact distinct base")
    clean_merge_head(git, head)
    flow.verify_anchor(git, head)
    flow.local_commit(git, base)
    git("merge-base", "--is-ancestor", base, head)
    endpoint = f"/pulls/{number}"
    before = api(endpoint)
    flow.ordinary_pr_identity(before, number, branch, head)
    if before.get("merged") is True:
        flow.verify_flow_range(git, options, base, head, ordinary=True)
        result = merge_receipt(git, api, before, number, branch, head, base, ref,
                               "ALREADY_MERGED_CONFIRMED")
        return dict(result, remote_write_attempted=False, review_and_ci_attested=False)
    flow.ordinary_pr_state(before, number, branch, head, base)
    # El auditor existente conserva los controles G01/G02 y su alcance histórico.
    plan = flow.audit_ordinary_pr(git, options, number, branch, head, base, api,
                                  actor_scoped=True)
    flow.require(plan["disposition"] == "EXACT_HEAD_MERGE_AFTER_INDEPENDENT_REVIEW",
                 "Ordinary PR is not ready for exact-head integration")

    def reviewed_cut():
        flow.verify_ordinary_policy(api, automatic=True)
        verify_permanent_policy(api)
        verify_confinement(api, confinement_ruleset)
        pr = api(endpoint)
        state = flow.ordinary_pr_state(pr, number, branch, head, base)
        flow.require(state == (None, "clean", True), "PR integration state changed")
        actor = actor_api()
        selected = review_id(api, number, reviewer, actor, pr.get("user", {}).get("login"), head)
        run_id = verify_exact_ci(api, number, branch, head, base, plan["hosted_run"])
        flow.require(flow.remote_tip(git, ref) == head
                     and flow.remote_tip(git, flow.DEVELOP) == base,
                     "Reviewed remote identity changed")
        return actor_login(actor), selected, run_id

    verified = reviewed_cut()
    review_receipt = dict(reviewer=reviewer, integration_actor=verified[0],
                          review_id=verified[1], hosted_run=verified[2],
                          confinement_ruleset=confinement_ruleset,
                          review_and_ci_attested=True)
    if not apply:
        return dict(review_receipt, disposition="READY_FOR_EXACT_HEAD_MERGE",
                    number=number, branch=branch, head=head, base=base,
                    remote_write=False, merge_method="merge")
    clean_merge_head(git, head)
    flow.require(reviewed_cut() == verified, "Independent approval or authority changed")
    # El servidor aplica CAS del HEAD, strict verify, aprobaciones y confinamiento
    # de destino. No hay CAS de base ni un segundo intento sobre el PR.
    try:
        response = merge_api(number, head)
        flow.require(response.get("merged") is True and isinstance(response.get("sha"), str)
                     and flow.exact_oid(response["sha"]), "Merge response not confirmed")
    except (ValueError, OSError) as error:
        try:
            result = merge_receipt(git, api, api(endpoint), number, branch, head, base, ref,
                                   "MERGED_CONFIRMED_AFTER_UNCERTAIN_RESPONSE")
            return dict(result, **review_receipt, remote_write_attempted=True)
        except (ValueError, KeyError, OSError, subprocess.CalledProcessError) as readback_error:
            raise ValueError("Merge outcome unconfirmed; do not retry before reconciliation") from readback_error
    result = merge_receipt(git, api, api(endpoint), number, branch, head, base, ref,
                           "MERGED_CONFIRMED", response["sha"])
    return dict(result, **review_receipt, remote_write_attempted=True)

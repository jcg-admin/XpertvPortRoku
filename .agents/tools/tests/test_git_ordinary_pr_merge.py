"""Caracteriza integración de PR por SHA exacto sin credenciales reales."""

import copy
import io
import json
import os
from pathlib import Path
import subprocess
import sys
import unittest
from unittest.mock import Mock, patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import branch_flow as flow
import github_rest as rest
import ordinary_pr_merge as merge
import integrate_bundles_publish as publish

HEAD = "a" * 40
BASE = "b" * 40
MERGED = "c" * 40
TREE = "d" * 40
ADVANCED = "e" * 40
OTHER = "f" * 40
NUMBER = 53
BRANCH = "feature/catalog-owner"
REF = "refs/heads/" + BRANCH
RULESET = 12345
REVIEWER = "quality-reviewer"
ACTOR = {"login": "merge-integrator", "id": 17}
PR = {
    "number": NUMBER, "state": "open", "draft": False, "merged": False,
    "user": {"login": "author-user"},
    "head": {"sha": HEAD, "ref": BRANCH, "repo": {"full_name": rest.REPO}},
    "base": {"sha": BASE, "ref": "develop", "repo": {"full_name": rest.REPO}},
    "auto_merge": None, "mergeable_state": "clean", "mergeable": True,
}
SETTINGS = {
    "full_name": rest.REPO, "allow_auto_merge": True, "allow_merge_commit": True,
    "allow_squash_merge": False, "allow_rebase_merge": False, "delete_branch_on_merge": True,
    "merge_commit_title": "MERGE_MESSAGE", "merge_commit_message": "PR_TITLE",
}
DEVELOP_POLICY = {
    "id": 30831070, "enforcement": "active", "current_user_can_bypass": "never",
    "target": "branch", "source_type": "Repository", "source": rest.REPO,
    "conditions": {"ref_name": {"include": [flow.DEVELOP], "exclude": []}},
    "bypass_actors": [],
    "rules": [
        {"type": "pull_request", "parameters": {
            "allowed_merge_methods": ["merge"],
            "required_review_thread_resolution": True,
            "required_approving_review_count": 1,
            "dismiss_stale_reviews_on_push": True,
            "require_last_push_approval": True,
        }},
        {"type": "required_status_checks", "parameters": {
            "strict_required_status_checks_policy": True,
            "required_status_checks": [{"context": "verify", "integration_id": 15368}],
        }},
    ],
}
CONFINEMENT = {
    "id": RULESET, "enforcement": "active", "current_user_can_bypass": "never",
    "target": "branch", "source_type": "Repository", "source": rest.REPO,
    "conditions": {"ref_name": {"include": ["~ALL"], "exclude": [flow.DEVELOP]}},
    "bypass_actors": [{"actor_id": 5, "actor_type": "RepositoryRole"}],
    "rules": [{"type": "update", "parameters": {"update_allows_fetch_and_merge": False}}],
}
PERMANENT = {
    "id": 30762239, "target": "branch", "source_type": "Repository",
    "source": rest.REPO, "enforcement": "active", "current_user_can_bypass": "never",
    "conditions": {"ref_name": {
        "include": ["refs/heads/main", "refs/heads/test", flow.DEVELOP], "exclude": []}},
    "bypass_actors": [],
    "rules": [{"type": "deletion"}, {"type": "non_fast_forward"}],
}
REVIEW = {
    "id": 19, "state": "APPROVED", "commit_id": HEAD,
    "user": {"login": REVIEWER}, "author_association": "COLLABORATOR",
    "submitted_at": "2026-12-30T12:00:00Z",
}
ASSOCIATION = {
    "number": NUMBER, "head": {"sha": HEAD, "ref": BRANCH},
    "base": {"sha": BASE, "ref": "develop"},
}
RUN = {
    "id": 71, "head_sha": HEAD, "head_branch": BRANCH, "event": "pull_request",
    "status": "completed", "conclusion": "success", "path": ".github/workflows/verify.yml",
    "head_repository": {"full_name": rest.REPO}, "check_suite_id": 72,
    "pull_requests": [ASSOCIATION],
}
CHECK = {
    "id": 73, "name": "verify", "head_sha": HEAD, "status": "completed",
    "conclusion": "success", "app": {"id": 15368}, "check_suite": {"id": 72},
}
COMMIT = {"sha": MERGED, "tree": {"sha": TREE},
          "parents": [{"sha": BASE}, {"sha": HEAD}],
          "message": f"Merge pull request #{NUMBER} from jcg-admin/{BRANCH}\n\nReviewed PR"}


class OrdinaryMergeTests(unittest.TestCase):
    def setUp(self):
        self.pr = copy.deepcopy(PR)
        self.settings = copy.deepcopy(SETTINGS)
        self.develop_policy = copy.deepcopy(DEVELOP_POLICY)
        self.confinement = copy.deepcopy(CONFINEMENT)
        self.permanent = copy.deepcopy(PERMANENT)
        self.reviews = [copy.deepcopy(REVIEW)]
        self.run = copy.deepcopy(RUN)
        self.check = copy.deepcopy(CHECK)
        self.commit = copy.deepcopy(COMMIT)
        self.actor = copy.deepcopy(ACTOR)
        self.reviewer_permission = "write"
        self.refs = {flow.DEVELOP: BASE, REF: HEAD}
        self.api_calls = []
        self.ancestry = {(flow.BOOTSTRAP_BASE, HEAD), (BASE, HEAD), (BASE, ADVANCED),
                         (ADVANCED, HEAD)}
        self.paths = [("xupertv-lib/src/components/Example.brs",)]
        self.index_flags = b"H src/example.brs\0"
        self.merge_call = Mock(side_effect=self.merge_once)

    def git(self, *args, raw=False):
        if args[0] == "ls-files":
            return self.index_flags
        if args[0] == "ls-remote":
            return f"{self.refs[args[2]]}\t{args[2]}" if args[2] in self.refs else ""
        if args[0] == "cat-file":
            return "commit"
        if args[0] == "rev-parse":
            if args[1] == "--is-shallow-repository":
                return "false"
            return TREE if args[1] == HEAD + "^{tree}" else HEAD
        if args[0] == "status":
            return ""
        if args[0] == "merge-base":
            if args[2:] not in self.ancestry:
                raise subprocess.CalledProcessError(1, args)
            return ""
        if args[0] == "log":
            return HEAD + " " + BASE
        raise AssertionError(args)

    def api(self, endpoint, payload=None):
        self.api_calls.append((endpoint, payload))
        self.assertIsNone(payload, "Only the dedicated merge function may write")
        if endpoint == "":
            return copy.deepcopy(self.settings)
        if endpoint == "/rulesets/30831070":
            return copy.deepcopy(self.develop_policy)
        if endpoint == "/rulesets/30762239":
            return copy.deepcopy(self.permanent)
        if endpoint == f"/rulesets/{RULESET}":
            return copy.deepcopy(self.confinement)
        if endpoint == f"/pulls/{NUMBER}":
            return copy.deepcopy(self.pr)
        if endpoint.startswith("/collaborators/") and endpoint.endswith("/permission"):
            from urllib.parse import unquote
            login = unquote(endpoint.split("/")[2])
            return {"permission": self.reviewer_permission, "user": {"login": login}}
        if endpoint == f"/pulls/{NUMBER}/reviews?per_page=100&page=1":
            return copy.deepcopy(self.reviews)
        if endpoint.startswith("/actions/workflows/verify.yml/runs?"):
            return {"workflow_runs": [copy.deepcopy(self.run)]}
        if endpoint.startswith("/commits/" + HEAD + "/check-runs?"):
            return {"total_count": 1, "check_runs": [copy.deepcopy(self.check)]}
        if endpoint == "/git/commits/" + MERGED:
            return copy.deepcopy(self.commit)
        if endpoint == "/compare/" + MERGED + "..." + OTHER:
            return {"base_commit": {"sha": MERGED}, "merge_base_commit": {"sha": MERGED},
                    "status": "ahead", "ahead_by": 1}
        raise AssertionError(endpoint)

    def merge_once(self, number, sha):
        self.assertEqual((number, sha), (NUMBER, HEAD))
        self.pr.update(state="closed", merged=True, merge_commit_sha=MERGED)
        self.refs[flow.DEVELOP] = MERGED
        del self.refs[REF]
        return {"merged": True, "sha": MERGED}

    def call(self, apply=False, branch=BRANCH, head=HEAD, reviewer=REVIEWER):
        with patch.object(publish, "publication_changes", return_value=self.paths), \
             patch.object(publish, "verify_publication_range"):
            return merge.integrate_ordinary_pr(
                self.git, {}, NUMBER, branch, head, BASE, reviewer, RULESET,
                apply=apply, api=self.api, actor_api=lambda: self.actor, merge_api=self.merge_call)

    def blocked(self):
        with self.assertRaises((ValueError, subprocess.CalledProcessError)):
            self.call(apply=True)
        self.merge_call.assert_not_called()

    def test_plan_is_read_only_and_apply_has_exact_merge_receipt(self):
        plan = self.call()
        self.assertEqual(plan["disposition"], "READY_FOR_EXACT_HEAD_MERGE")
        self.merge_call.assert_not_called()
        receipt = self.call(apply=True)
        self.merge_call.assert_called_once_with(NUMBER, HEAD)
        self.assertEqual(receipt["disposition"], "MERGED_CONFIRMED")
        self.assertEqual(receipt["merge"], MERGED)
        self.assertEqual(receipt["head"], HEAD)
        self.assertEqual(receipt["actual_base"], BASE)
        self.assertEqual(receipt["cleanup"], "NATIVE_RETIREMENT_CONFIRMED")
        self.assertEqual(receipt["review_id"], REVIEW["id"])
        self.assertEqual(receipt["hosted_run"], RUN["id"])
        self.assertTrue(receipt["review_and_ci_attested"])
        self.assertEqual(receipt["hosted_merge_subject"], COMMIT["message"].splitlines()[0])

    def test_rejects_missing_or_noncanonical_hosted_title_default(self):
        for title in (None, "PR_TITLE", "merge_message", ["MERGE_MESSAGE"]):
            with self.subTest(title=title):
                self.settings = copy.deepcopy(SETTINGS)
                self.settings["merge_commit_title"] = title
                self.blocked()
        self.settings = copy.deepcopy(SETTINGS)
        del self.settings["merge_commit_title"]
        self.blocked()

    def test_body_default_is_known_but_does_not_override_classic_title(self):
        for body in ("PR_TITLE", "PR_BODY", "BLANK"):
            with self.subTest(body=body):
                self.settings["merge_commit_message"] = body
                self.assertEqual(self.call()["disposition"], "READY_FOR_EXACT_HEAD_MERGE")
        for body in (None, "CUSTOM", ["PR_TITLE"]):
            with self.subTest(body=body):
                self.settings["merge_commit_message"] = body
                self.blocked()
        del self.settings["merge_commit_message"]
        self.blocked()

    def test_default_change_during_final_review_denies_write(self):
        original_api = self.api
        reads = 0

        def changed(endpoint, payload=None):
            nonlocal reads
            if endpoint == "":
                reads += 1
                if reads >= 4:
                    self.settings["merge_commit_title"] = "PR_TITLE"
            return original_api(endpoint, payload)

        self.api = changed
        self.blocked()
        self.assertGreaterEqual(reads, 4)

    def test_post_merge_noncanonical_subject_never_credited_or_retried(self):
        self.commit["message"] = "Integrate verified ordinary PR tools\n\nExact tree"
        with self.assertRaisesRegex(ValueError, "hosted merge subject"):
            self.call(apply=True)
        self.merge_call.assert_called_once_with(NUMBER, HEAD)
        self.assertEqual(self.refs[flow.DEVELOP], MERGED)
        # Un merge ya realizado no adquiere autorización por un segundo intento.
        with self.assertRaisesRegex(ValueError, "hosted merge subject"):
            self.call(apply=True)
        self.merge_call.assert_called_once_with(NUMBER, HEAD)

    def test_post_merge_wrong_pr_or_branch_subject_is_not_credited(self):
        for message in (None, "", "Merge pull request #54 from jcg-admin/feature/catalog-owner",
                        "Merge pull request #53 from jcg-admin/feature/other"):
            with self.subTest(message=message):
                self.pr = copy.deepcopy(PR)
                self.refs = {flow.DEVELOP: BASE, REF: HEAD}
                self.commit = copy.deepcopy(COMMIT)
                self.commit["message"] = message
                self.merge_call.reset_mock()
                with self.assertRaises(ValueError):
                    self.call(apply=True)
                self.merge_call.assert_called_once_with(NUMBER, HEAD)

    def test_rejects_live_policy_without_exact_review_guards(self):
        for key, value in (("required_approving_review_count", 0),
                           ("dismiss_stale_reviews_on_push", False),
                           ("require_last_push_approval", False)):
            with self.subTest(key=key):
                self.develop_policy = copy.deepcopy(DEVELOP_POLICY)
                self.develop_policy["rules"][0]["parameters"][key] = value
                self.blocked()
        self.develop_policy = copy.deepcopy(DEVELOP_POLICY)
        self.develop_policy["current_user_can_bypass"] = "always"
        self.blocked()

    def test_retarged_base_not_confinable_with_missing_or_bypass_rule(self):
        for field, value in (
            ("current_user_can_bypass", "always"), ("enforcement", "disabled"),
            ("conditions", {"ref_name": {"include": ["refs/heads/main"], "exclude": []}}),
            ("rules", [{"type": "update", "parameters": {"update_allows_fetch_and_merge": True}}]),
        ):
            with self.subTest(field=field):
                self.confinement = copy.deepcopy(CONFINEMENT)
                self.confinement[field] = value
                self.blocked()

    def test_invalidated_review_and_nonindependent_actor_do_not_write(self):
        self.reviews = [{**REVIEW, "commit_id": ADVANCED}]
        self.blocked()
        self.reviews = [REVIEW, {**REVIEW, "id": 20, "state": "DISMISSED",
                                  "submitted_at": "2026-12-30T12:01:00Z"}]
        self.blocked()
        self.reviews = [{**REVIEW, "state": "COMMENTED"}]
        self.blocked()
        self.reviews = [REVIEW]
        self.actor["login"] = REVIEWER
        self.blocked()
        self.actor = ACTOR
        self.pr["user"]["login"] = REVIEWER
        self.blocked()

    def test_least_privilege_reader_may_omit_global_bypass_list(self):
        for policy in (self.develop_policy, self.permanent):
            del policy["bypass_actors"]
        result = self.call()
        self.assertEqual(result["disposition"], "READY_FOR_EXACT_HEAD_MERGE")
        self.develop_policy.pop("current_user_can_bypass")
        self.blocked()

    def test_reviewer_requires_repository_write_authority(self):
        for permission in ("read", "triage", "none"):
            self.reviewer_permission = permission
            self.blocked()

    def test_ci_exact_pr_base_head_and_check_suite_required(self):
        for associations in ([], [{**ASSOCIATION, "number": 54}],
                             [{**ASSOCIATION, "base": {"sha": ADVANCED, "ref": "develop"}}]):
            self.run["pull_requests"] = associations
            self.blocked()
        self.run = copy.deepcopy(RUN)
        for field, value in (("conclusion", "failure"), ("app", {"id": 1}),
                             ("check_suite", {"id": 666}), ("head_sha", OTHER)):
            with self.subTest(field=field):
                self.check = copy.deepcopy(CHECK)
                self.check[field] = value
                self.blocked()

    def test_hidden_index_flags_and_permanent_protection_deny_merge(self):
        for flag in (b"h", b"S", b"s"):
            self.index_flags = flag + b" src/example.brs\0"
            self.blocked()
        self.index_flags = b"H src/example.brs\0"
        self.permanent["rules"] = [{"type": "deletion"}]
        self.blocked()

    def test_review_order_is_submission_time_not_creation_id(self):
        self.reviews = [
            {**REVIEW, "id": 20},
            {**REVIEW, "id": 18, "state": "CHANGES_REQUESTED",
             "submitted_at": "2026-12-30T12:01:00Z"},
        ]
        self.blocked()

    def test_actor_identity_supports_bot_reviewer_but_not_missing_actor_id(self):
        self.reviews = [{**REVIEW, "user": {"login": "quality-app[bot]"}}]
        result = self.call(reviewer="quality-app[bot]")
        self.assertEqual(result["disposition"], "READY_FOR_EXACT_HEAD_MERGE")
        self.actor["id"] = None
        with self.assertRaises(ValueError):
            self.call(apply=True, reviewer="quality-app[bot]")
        self.merge_call.assert_not_called()

    def test_server_confinement_rejects_retarget_race_without_retry(self):
        def raced(number, head):
            self.pr["base"]["ref"] = "main"
            # Doble del servidor que aplica el ruleset ~ALL excepto develop.
            self.assertEqual(self.confinement["current_user_can_bypass"], "never")
            raise ValueError("HTTP 405")
        self.merge_call.side_effect = raced
        with self.assertRaises(ValueError):
            self.call(apply=True)
        self.merge_call.assert_called_once_with(NUMBER, HEAD)
        self.assertEqual(self.refs[flow.DEVELOP], BASE)

    def test_sensitive_paths_and_experimental_lane_never_write(self):
        self.paths = [("research/media/src/engine.c",)]
        self.blocked()
        with self.assertRaises(ValueError):
            self.call(apply=True, branch="feature/experimental-media-engine")
        self.merge_call.assert_not_called()

    def test_changed_head_or_base_rejected_before_mutation(self):
        self.refs[REF] = OTHER
        self.blocked()
        self.refs[REF] = HEAD
        self.pr["base"]["ref"] = "main"
        self.blocked()

    def test_head_cas_and_server_confinement_rejections_never_retry(self):
        def raced(number, head):
            self.pr["head"]["sha"] = OTHER
            raise ValueError("HTTP 409")
        self.merge_call.side_effect = raced
        with self.assertRaises(ValueError):
            self.call(apply=True)
        self.merge_call.assert_called_once_with(NUMBER, HEAD)

    def test_uncertain_merge_response_read_back_without_retry(self):
        def response_lost(number, head):
            self.merge_once(number, head)
            raise ValueError("timeout")
        self.merge_call.side_effect = response_lost
        result = self.call(apply=True)
        self.assertEqual(result["disposition"], "MERGED_CONFIRMED_AFTER_UNCERTAIN_RESPONSE")
        self.merge_call.assert_called_once_with(NUMBER, HEAD)
        result = self.call(apply=True)
        self.assertEqual(result["disposition"], "ALREADY_MERGED_CONFIRMED")
        self.assertFalse(result["remote_write_attempted"])
        self.assertFalse(result["review_and_ci_attested"])
        self.merge_call.assert_called_once_with(NUMBER, HEAD)

    def test_base_advance_inside_reviewed_tree_is_recorded(self):
        def raced(number, head):
            self.commit["parents"][0]["sha"] = ADVANCED
            response = self.merge_once(number, head)
            self.refs[flow.DEVELOP] = OTHER
            return response
        self.merge_call.side_effect = raced
        result = self.call(apply=True)
        self.assertEqual(result["actual_base"], ADVANCED)
        self.assertTrue(result["base_advanced_inside_reviewed_head"])
        self.assertEqual(result["develop"], OTHER)

    def test_wrong_parent_or_tree_not_credited(self):
        for key, replacement in (("parents", [{"sha": BASE}, {"sha": OTHER}]),
                                 ("tree", {"sha": OTHER})):
            with self.subTest(key=key):
                self.merge_call.reset_mock()
                self.pr = copy.deepcopy(PR)
                self.refs = {flow.DEVELOP: BASE, REF: HEAD}
                self.commit = copy.deepcopy(COMMIT)
                self.commit[key] = replacement
                with self.assertRaises(ValueError):
                    self.call(apply=True)
                self.merge_call.assert_called_once_with(NUMBER, HEAD)

    def test_cleanup_never_deletes_branch_that_has_new_head(self):
        def raced(number, head):
            response = self.merge_once(number, head)
            self.refs[REF] = OTHER
            return response
        self.merge_call.side_effect = raced
        result = self.call(apply=True)
        self.assertEqual(result["cleanup"], "PRESERVE_CHANGED_BRANCH")
        self.assertEqual(self.refs[REF], OTHER)
        self.assertTrue(all(payload is None for _, payload in self.api_calls))


class OrdinaryMergeLocalEnvironmentTests(unittest.TestCase):
    def test_git_environment_isolation_clears_redirections(self):
        injected = {
            "GIT_DIR": "/synthetic/another/.git",
            "GIT_WORK_TREE": "/synthetic/another",
            "GIT_CONFIG_COUNT": "5",
            "GIT_CONFIG_KEY_4": "core.worktree",
            "GIT_CONFIG_VALUE_4": "/synthetic/another",
            "GIT_GRAFT_FILE": "/synthetic/grafts",
            "XPR_GITHUB_TOKEN": "fixture-not-used",
        }
        with patch.dict(os.environ, injected, clear=True):
            merge.isolate_merge_git_environment()
            self.assertNotIn("GIT_DIR", os.environ)
            self.assertNotIn("GIT_WORK_TREE", os.environ)
            self.assertNotIn("GIT_CONFIG_KEY_4", os.environ)
            self.assertEqual(os.environ["GIT_GRAFT_FILE"], os.devnull)
            self.assertEqual(os.environ["GIT_NO_REPLACE_OBJECTS"], "1")
            self.assertEqual(os.environ["GIT_NO_LAZY_FETCH"], "1")
            self.assertEqual(os.environ["GIT_CONFIG_VALUE_2"], "always")


class OrdinaryMergeTransportTests(unittest.TestCase):
    def test_transport_put_fixed_sha_and_merge_method(self):
        with patch.dict(os.environ, {"XPR_GITHUB_TOKEN": "fixture-token"}, clear=True), \
             patch.object(rest, "build_opener") as opener:
            opener.return_value.open.side_effect = [
                io.BytesIO(json.dumps(SETTINGS).encode()),
                io.BytesIO(json.dumps({"merged": True, "sha": MERGED}).encode()),
            ]
            self.assertEqual(rest.github_merge_pr(NUMBER, HEAD)["sha"], MERGED)
            requests = [call.args[0] for call in opener.return_value.open.call_args_list]
            self.assertEqual([req.get_method() for req in requests], ["GET", "PUT"])
            self.assertEqual(requests[0].full_url, rest.API_ROOT)
            self.assertIsNone(requests[0].data)
            req = requests[1]
            self.assertEqual(req.get_method(), "PUT")
            self.assertEqual(req.full_url, rest.API_ROOT + f"/pulls/{NUMBER}/merge")
            self.assertEqual(json.loads(req.data), {"sha": HEAD, "merge_method": "merge"})

    def test_transport_refuses_unverified_default_before_put(self):
        with patch.dict(os.environ, {"XPR_GITHUB_TOKEN": "fixture-token"}, clear=True), \
             patch.object(rest, "build_opener") as opener:
            settings = {**SETTINGS, "merge_commit_title": "PR_TITLE"}
            opener.return_value.open.return_value = io.BytesIO(json.dumps(settings).encode())
            with self.assertRaisesRegex(ValueError, "merge defaults"):
                rest.github_merge_pr(NUMBER, HEAD)
            opener.return_value.open.assert_called_once()
            req = opener.return_value.open.call_args.args[0]
            self.assertEqual(req.get_method(), "GET")
            self.assertEqual(req.full_url, rest.API_ROOT)

    def test_transport_requires_token_and_exact_identity(self):
        with patch.dict(os.environ, {}, clear=True), patch.object(rest, "build_opener") as opener:
            for number, head in ((NUMBER, HEAD), (0, HEAD), (NUMBER, "bad"), (True, HEAD)):
                with self.assertRaises(ValueError):
                    rest.github_merge_pr(number, head)
            opener.assert_not_called()

    def test_generic_rest_does_not_admit_merge_write(self):
        with patch.object(rest, "build_opener") as opener:
            with self.assertRaises(ValueError):
                rest.github_api(f"/pulls/{NUMBER}/merge", {"sha": HEAD})
            opener.assert_not_called()


if __name__ == "__main__":
    unittest.main()

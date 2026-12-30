"""Caracteriza el diagnóstico de PR ordinarios sin escritura remota."""

import copy
import io
from pathlib import Path
import subprocess
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import branch_flow as flow
import github_rest as rest
import integrate_bundles_publish as publish

HEAD = "a" * 40
BASE = "b" * 40
BRANCH = "feature/catalog-owner"
NUMBER = 53
RULE = {
    "id": 30831070, "enforcement": "active",
    "conditions": {"ref_name": {"include": ["refs/heads/develop"], "exclude": []}},
    "bypass_actors": [],
    "rules": [
        {"type": "pull_request", "parameters": {
            "allowed_merge_methods": ["merge"],
            "required_review_thread_resolution": True,
        }},
        {"type": "required_status_checks", "parameters": {
            "strict_required_status_checks_policy": True,
            "required_status_checks": [{"context": "verify", "integration_id": 15368}],
        }},
    ],
}
SETTINGS = {
    "full_name": rest.REPO,
    "allow_auto_merge": True,
    "merge_commit_title": "MERGE_MESSAGE",
    "merge_commit_message": "PR_TITLE",
    "allow_merge_commit": True,
    "allow_squash_merge": False,
    "allow_rebase_merge": False,
    "delete_branch_on_merge": True,
}
PR = {
    "number": NUMBER, "state": "open", "draft": False,
    "head": {"sha": HEAD, "ref": BRANCH, "repo": {"full_name": rest.REPO}},
    "base": {"sha": BASE, "ref": "develop", "repo": {"full_name": rest.REPO}},
    "auto_merge": None, "mergeable_state": "clean", "mergeable": True,
}
RUN = {
    "head_sha": HEAD, "head_branch": BRANCH, "event": "pull_request",
    "status": "completed", "conclusion": "success",
    "path": ".github/workflows/verify.yml",
    "head_repository": {"full_name": rest.REPO},
    "pull_requests": [],
    "id": 999,
}


class OrdinaryPullRequestAuditTests(unittest.TestCase):
    def setUp(self):
        self.pr = copy.deepcopy(PR)
        self.settings = copy.deepcopy(SETTINGS)
        self.rule = copy.deepcopy(RULE)
        self.runs = [copy.deepcopy(RUN)]
        self.remote = {"refs/heads/develop": BASE, "refs/heads/" + BRANCH: HEAD}
        self.changes = [("xupertv-lib/src/components/Example.brs",)]
        self.calls = []
        self.api_calls = []
        self.dirty = False
        self.divergent = False

    def git(self, *args):
        self.calls.append(args)
        if args[0] == "ls-remote":
            oid = self.remote[args[2]]
            return f"{oid}\t{args[2]}"
        if args[0] == "cat-file":
            return "commit"
        if args[0] == "rev-parse":
            return "false" if args[1] == "--is-shallow-repository" else HEAD
        if args[0] == "status":
            return " M file" if self.dirty else ""
        if args[0] == "merge-base":
            if args[2:] == (BASE, HEAD) and self.divergent:
                raise subprocess.CalledProcessError(1, args)
            return ""
        if args[0] == "log":
            return HEAD + " " + BASE
        raise AssertionError(args)

    def api(self, endpoint, payload=None):
        self.api_calls.append((endpoint, payload))
        self.assertIsNone(payload, "La auditoría no puede escribir en GitHub")
        if endpoint == "":
            return self.settings
        if endpoint == "/rulesets/30831070":
            return self.rule
        if endpoint == f"/pulls/{NUMBER}":
            return self.pr
        if endpoint.startswith("/actions/workflows/verify.yml/runs?"):
            return {"workflow_runs": self.runs}
        raise AssertionError(endpoint)

    def audit(self, branch=BRANCH, head=HEAD, base=BASE, number=NUMBER):
        with patch.object(publish, "publication_changes", return_value=self.changes), \
             patch.object(publish, "verify_publication_range") as gate:
            result = flow.audit_ordinary_pr(self.git, {}, number, branch, head, base, self.api)
            gate.assert_called_once_with(self.git, {}, base, head)
            return result

    def test_pass_still_denies_unsafe_enrollment(self):
        result = self.audit()
        self.assertEqual(result["automatic_enrollment"], "BLOCKED_HEAD_IMMUTABILITY_UNVERIFIED")
        self.assertEqual(result["disposition"], "EXACT_HEAD_MERGE_AFTER_INDEPENDENT_REVIEW")
        self.assertEqual(result["expected_head"], HEAD)
        self.assertEqual(result["expected_base"], BASE)
        self.assertEqual(result["merge_method"], "merge")
        self.assertEqual(result["hosted_verification"], "HEAD_PASS")
        self.assertEqual(result["hosted_run"], 999)
        self.assertFalse(result["remote_write"])
        self.assertTrue(result["independent_review_required"])
        self.assertGreaterEqual(self.api_calls.count((f"/pulls/{NUMBER}", None)), 2)

    def test_rejects_nonordinary_branches_before_network(self):
        for branch in ("feature/experimental-media-engine", "feature/experimental-other",
                       "feature/experimental", "fix/experimental_media",
                       "release/v2.0.57", "develop", "main", "test",
                       "ci/workflow-publication", "intake/dot/reviewed"):
            with self.subTest(branch=branch), self.assertRaisesRegex(ValueError, "ordinary"):
                self.audit(branch=branch)
        self.assertEqual(self.api_calls, [])

    def test_rejects_unreviewed_head_base_and_fork(self):
        for field, replacement in (("head", {"sha": "c" * 40}),
                                   ("base", {"sha": "c" * 40}),
                                   ("head", {"repo": {"full_name": "other/fork"}}),
                                   ("base", {"ref": "test"})):
            with self.subTest(field=field, replacement=replacement):
                self.pr = copy.deepcopy(PR)
                self.pr[field].update(replacement)
                with self.assertRaises(ValueError):
                    self.audit()

    def test_rejects_draft_closed_or_wrong_number(self):
        for field, value in (("draft", True), ("state", "closed"), ("number", 54)):
            with self.subTest(field=field):
                self.pr = copy.deepcopy(PR)
                self.pr[field] = value
                with self.assertRaises(ValueError):
                    self.audit()

    def test_rejects_changed_remote_and_divergent_base(self):
        self.remote["refs/heads/" + BRANCH] = "c" * 40
        with self.assertRaises(ValueError):
            self.audit()
        self.remote["refs/heads/" + BRANCH] = HEAD
        self.divergent = True
        with self.assertRaises(subprocess.CalledProcessError):
            self.audit()

    def test_rejects_dirty_head(self):
        self.dirty = True
        with self.assertRaisesRegex(ValueError, "clean"):
            self.audit()

    def test_rejects_insufficient_rules_or_merge_settings(self):
        self.settings["allow_squash_merge"] = True
        with self.assertRaises(ValueError):
            self.audit()
        self.settings = copy.deepcopy(SETTINGS)
        self.rule["bypass_actors"] = [{"actor_id": 1}]
        with self.assertRaises(ValueError):
            self.audit()
        self.rule = copy.deepcopy(RULE)
        self.rule["rules"][1]["parameters"]["strict_required_status_checks_policy"] = False
        with self.assertRaises(ValueError):
            self.audit()

    def test_sensitive_history_refused_even_if_final_diff_is_safe(self):
        for path in (".github/workflows/verify.yml", ".agents/tools/publication.py",
                     "build/ci/branch_flow.sh", "doc/standards/governance-detail.rst",
                     "private-custody/key", "my.zip"):
            with self.subTest(path=path):
                self.changes = [(path,), ("xupertv-lib/src/normal.brs",)]
                with self.assertRaises(ValueError):
                    self.audit()

    def test_experimental_history_and_repository_controls_are_not_ordinary(self):
        for path in (
            "research/media/src/experimental_engine.c", ".gitmodules",
            ".gitattributes", ".gitignore", ".python-version", "global.json",
            "pyproject.toml", "uv.lock", "tests/ci/test_public_workflow.py",
            "tests/toolchain/test_environment_profiles.py",
            "research/evidence/baseline.sha256", "research/runs/lab.log",
            "research/checksums.sha256", "doc/quality/quality-detail.rst",
            "doc/quality/qualification-register.rst",
        ):
            with self.subTest(path=path):
                self.changes = [(path,)]
                with self.assertRaisesRegex(ValueError, "separate scope review"):
                    self.audit()

    def test_product_source_and_product_regression_remain_ordinary(self):
        self.changes = [
            ("xupertv-lib/src/components/Example.brs",),
            ("tests/roku/run_example.brs",),
            ("doc/quality/recovery-verification.rst",),
        ]
        self.assertEqual(self.audit()["disposition"],
                         "EXACT_HEAD_MERGE_AFTER_INDEPENDENT_REVIEW")

    def test_pending_and_failure_never_authorize_exact_head_merge(self):
        for runs in ([], [{**RUN, "status": "in_progress", "conclusion": None}],
                     [{**RUN, "conclusion": "failure"}]):
            self.runs = runs
            result = self.audit()
            self.assertEqual(result["disposition"], "WAIT_FOR_HOSTED_VERIFICATION")
            self.assertEqual(result["automatic_enrollment"], "BLOCKED_HEAD_IMMUTABILITY_UNVERIFIED")

    def test_wrong_workflow_run_identity_rejected(self):
        for field, value in (("head_sha", BASE), ("path", ".github/workflows/other.yml"),
                             ("head_branch", "feature/other"), ("event", "push"),
                             ("head_repository", {"full_name": "other/fork"})):
            with self.subTest(field=field):
                self.runs = [{**RUN, field: value}]
                with self.assertRaises(ValueError):
                    self.audit()

    def test_existing_enrollment_not_reenrolled_or_merged(self):
        self.pr["auto_merge"] = {"merge_method": "merge"}
        result = self.audit()
        self.assertEqual(result["disposition"], "REVIEW_EXISTING_ENROLLMENT")
        self.assertFalse(result["remote_write"])

    def test_not_clean_server_does_not_recommend_merge(self):
        for state, mergeable in (("blocked", True), ("clean", False),
                                 ("clean", None)):
            with self.subTest(state=state, mergeable=mergeable):
                self.pr["mergeable_state"] = state
                self.pr["mergeable"] = mergeable
                result = self.audit()
                self.assertEqual(result["disposition"], "WAIT_FOR_GITHUB_REQUIREMENTS")

    def test_pull_request_head_or_base_changes_before_return(self):
        for side in ("head", "base"):
            self.pr = copy.deepcopy(PR)
            def api(endpoint, payload=None):
                value = self.api(endpoint, payload)
                if "verify.yml/runs?" in endpoint:
                    self.pr[side]["sha"] = "c" * 40
                return value
            with self.subTest(side=side), \
                 patch.object(publish, "publication_changes", return_value=self.changes), \
                 patch.object(publish, "verify_publication_range"):
                with self.assertRaises(ValueError):
                    flow.audit_ordinary_pr(self.git, {}, NUMBER, BRANCH, HEAD, BASE, api)

    def test_policy_race_before_return_fails_closed(self):
        def api(endpoint, payload=None):
            value = self.api(endpoint, payload)
            if "verify.yml/runs?" in endpoint:
                self.settings["allow_squash_merge"] = True
            return value
        with patch.object(publish, "publication_changes", return_value=self.changes), \
             patch.object(publish, "verify_publication_range"):
            with self.assertRaises(ValueError):
                flow.audit_ordinary_pr(self.git, {}, NUMBER, BRANCH, HEAD, BASE, api)

    def test_sensitive_merge_parent_refused(self):
        def history(*args):
            if args[0] == "log":
                return HEAD + " " + BASE + " " + "c" * 40
            return self.git(*args)
        transitions = [
            [("xupertv-lib/src/normal.brs",)],
            [(".github/workflows/verify.yml",)],
        ]
        with patch.object(publish, "publication_changes", side_effect=transitions), \
             patch.object(publish, "verify_publication_range") as gate:
            with self.assertRaises(ValueError):
                flow.audit_ordinary_pr(history, {}, NUMBER, BRANCH, HEAD, BASE, self.api)
            gate.assert_not_called()

    def test_remote_race_before_return_fails_closed(self):
        def api(endpoint, payload=None):
            value = self.api(endpoint, payload)
            if "verify.yml/runs?" in endpoint:
                self.remote["refs/heads/develop"] = "c" * 40
            return value
        with patch.object(publish, "publication_changes", return_value=self.changes), \
             patch.object(publish, "verify_publication_range"):
            with self.assertRaises(ValueError):
                flow.audit_ordinary_pr(self.git, {}, NUMBER, BRANCH, HEAD, BASE, api)


class OrdinaryPullRequestTransportTests(unittest.TestCase):
    def test_fixed_read_paths_only(self):
        endpoints = ("", "/rulesets/30831070", "/pulls/53",
                     "/actions/workflows/verify.yml/runs?event=pull_request&head_sha="
                     + HEAD + "&per_page=1")
        for endpoint in endpoints:
            with self.subTest(endpoint=endpoint), patch.object(rest, "build_opener") as opener:
                opener.return_value.open.return_value = io.BytesIO(b"{}")
                self.assertEqual(rest.github_api(endpoint), {})
                request = opener.return_value.open.call_args.args[0]
                self.assertEqual(request.get_method(), "GET")
                self.assertEqual(request.full_url, rest.API_ROOT + endpoint)

    def test_new_paths_never_allow_writes(self):
        for endpoint in ("", "/rulesets/30831070", "/pulls/53",
                         "/pulls/0", "/pulls/53/merge", "/graphql",
                         "/rulesets/1", "/pulls/53?evil=1"):
            with self.subTest(endpoint=endpoint), patch.object(rest, "build_opener") as opener:
                with self.assertRaises(ValueError):
                    rest.github_api(endpoint, {"merge_method": "merge"})
                opener.assert_not_called()


if __name__ == "__main__":
    unittest.main()

"""Comprueba límites de publicación y promoción sin tocar GitHub."""

import io
import json
import os
from pathlib import Path
import subprocess
import sys
import unittest
from unittest.mock import patch, Mock
from urllib.error import HTTPError

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import branch_flow as flow
import github_rest as rest
import integrate_bundles_publish as publish

HEAD = "a" * 40
PREVIOUS = "b" * 40
FEATURE = "refs/heads/feature/video-owner"


class BranchFlowTests(unittest.TestCase):
    def setUp(self):
        self.remote = {}
        self.head = HEAD
        self.dirty = False
        self.divergent = set()
        self.calls = []
        self.hosted = Mock()

    def git(self, *args):
        self.calls.append(args)
        if args[0] == "ls-remote":
            oid = self.remote.get(args[2])
            return f"{oid}\t{args[2]}" if oid else ""
        if args[0] == "cat-file":
            return "commit"
        if args[0] == "rev-parse":
            return "false" if args[1] == "--is-shallow-repository" else self.head
        if args[0] == "status":
            return " M file" if self.dirty else ""
        if args[0] == "log":
            return ""
        if args[0] == "merge-base":
            if args[2:] in self.divergent:
                raise subprocess.CalledProcessError(1, args)
            return ""
        raise AssertionError(args)

    def base(self, ref, previous=flow.ZERO):
        return flow.flow_base(self.git, ref, HEAD, previous, self.hosted)

    def test_workflow_controller_is_only_exact_ci_branch_and_create_once(self):
        self.assertTrue(flow.allowed_ref(flow.WORKFLOW_CONTROLLER))
        self.assertFalse(flow.allowed_ref("refs/heads/ci/other"))
        self.remote[flow.DEVELOP] = PREVIOUS
        self.assertEqual(flow.flow_base(self.git, flow.WORKFLOW_CONTROLLER, HEAD,
                                        flow.ZERO, self.hosted), PREVIOUS)
        self.remote[flow.WORKFLOW_CONTROLLER] = PREVIOUS
        with self.assertRaisesRegex(ValueError, "initial publication"):
            flow.flow_base(self.git, flow.WORKFLOW_CONTROLLER, HEAD, PREVIOUS, self.hosted)

    def test_create_develop_only_from_pinned_commit_without_historical_ref(self):
        self.assertEqual(self.base(flow.DEVELOP), flow.BOOTSTRAP_BASE)
        self.hosted.assert_not_called()
        self.assertIn(("merge-base", "--is-ancestor", flow.BOOTSTRAP_BASE, HEAD), self.calls)
        self.assertNotIn(("ls-remote", "origin", "refs/heads/xpr-integration-03651b0d"),
                         self.calls)
        self.divergent.add((flow.BOOTSTRAP_BASE, HEAD))
        with self.assertRaises(subprocess.CalledProcessError):
            self.base(flow.DEVELOP)

    def test_existing_develop_requires_pull_request_even_for_fast_forward(self):
        self.remote[flow.DEVELOP] = PREVIOUS
        with self.assertRaisesRegex(ValueError, "pull request"):
            self.base(flow.DEVELOP, PREVIOUS)
        record = f"{HEAD} {HEAD} {flow.DEVELOP} {PREVIOUS}\n".encode()
        with patch.dict(os.environ, {"XPR_BRANCH_FLOW": "apply", "XPR_FLOW_EXPECTED": PREVIOUS}), \
                patch.object(publish, "publication_commands", return_value=(self.git, {})), \
                patch.object(publish, "verify_publication_range") as gate:
            with self.assertRaisesRegex(ValueError, "pull request"):
                publish.verify_pre_push(Path.cwd(), record)
            gate.assert_not_called()

    def test_update_work_checks_previous_remote_ancestor(self):
        self.remote.update({flow.DEVELOP: flow.BOOTSTRAP_BASE, FEATURE: PREVIOUS})
        self.assertEqual(self.base(FEATURE, PREVIOUS), PREVIOUS)
        self.divergent.add((PREVIOUS, HEAD))
        with self.assertRaises(subprocess.CalledProcessError):
            self.base(FEATURE, PREVIOUS)

    def test_new_work_branch_starts_at_develop(self):
        self.remote[flow.DEVELOP] = PREVIOUS
        self.assertEqual(self.base(FEATURE), PREVIOUS)
        self.divergent.add((PREVIOUS, HEAD))
        with self.assertRaises(subprocess.CalledProcessError):
            self.base(FEATURE)

    def test_new_experimental_work_starts_at_experimental_tip(self):
        experimental = "refs/heads/feature/experimental-media-engine"
        experimental_tip = "c" * 40
        self.remote.update({flow.DEVELOP: PREVIOUS, experimental: experimental_tip})
        self.divergent.add((PREVIOUS, HEAD))
        for ref in ("refs/heads/feature/experimental-segments",
                    "refs/heads/fix/experimental-audio"):
            with self.subTest(ref=ref):
                self.assertEqual(self.base(ref), experimental_tip)
        self.assertIn(("merge-base", "--is-ancestor", experimental_tip, HEAD), self.calls)
        self.assertNotIn(("merge-base", "--is-ancestor", PREVIOUS, HEAD), self.calls)

    def test_experimental_work_rejects_missing_or_divergent_anchor(self):
        experimental = "refs/heads/feature/experimental-media-engine"
        ref = "refs/heads/feature/experimental-segments"
        self.remote[flow.DEVELOP] = PREVIOUS
        with self.assertRaises(ValueError):
            self.base(ref)
        self.remote[experimental] = "c" * 40
        self.divergent.add(("c" * 40, HEAD))
        with self.assertRaises(subprocess.CalledProcessError):
            self.base(ref)

    def test_similar_work_name_does_not_select_experimental_lane(self):
        self.remote[flow.DEVELOP] = PREVIOUS
        self.assertEqual(self.base("refs/heads/feature/experimentalism"), PREVIOUS)

    def test_experimental_pr_targets_only_experimental_line(self):
        ref = "refs/heads/fix/experimental-audio"
        self.remote.update({flow.DEVELOP: PREVIOUS, flow.EXPERIMENTAL: "c" * 40,
                            ref: HEAD})
        api = Mock(return_value={"number": 42})
        self.assertEqual(flow.open_work_pr(self.git, ref, "fix/experimental-audio",
                                           HEAD, "Check audio", api), {"number": 42})
        self.assertEqual(api.call_args.args[1]["base"], "feature/experimental-media-engine")
        self.assertNotIn(("ls-remote", "origin", flow.DEVELOP), self.calls)
        self.divergent.add(("c" * 40, HEAD))
        with self.assertRaises(subprocess.CalledProcessError):
            flow.open_work_pr(self.git, ref, "fix/experimental-audio", HEAD, "Check audio", api)
        self.assertEqual(api.call_count, 1)

    def test_experimental_line_cannot_be_pushed_directly(self):
        self.remote[flow.EXPERIMENTAL] = PREVIOUS
        with self.assertRaisesRegex(ValueError, "pull request"):
            self.base(flow.EXPERIMENTAL, PREVIOUS)

    def test_experimental_destination_race_rejects_stale_plan(self):
        ref = "refs/heads/fix/experimental-audio"
        self.remote.update({flow.EXPERIMENTAL: "c" * 40, ref: PREVIOUS})
        with self.assertRaisesRegex(ValueError, "changed"):
            self.base(ref, flow.ZERO)

    def test_test_requires_exact_develop_and_hosted_success(self):
        self.remote[flow.DEVELOP] = HEAD
        self.assertEqual(self.base(flow.TEST), flow.BOOTSTRAP_BASE)
        self.hosted.assert_called_once_with(HEAD)
        self.hosted.side_effect = ValueError("No approved hosted run")
        with self.assertRaisesRegex(ValueError, "No approved"):
            self.base(flow.TEST)
        self.remote[flow.DEVELOP] = PREVIOUS
        with self.assertRaisesRegex(ValueError, "exact published develop"):
            self.base(flow.TEST)

    def test_rejects_dirty_stale_and_unsupported_refs(self):
        for ref in ("refs/heads/main", "refs/heads/work", "refs/tags/v2.0.57",
                    "refs/heads/xpr-dot-delivery", "refs/heads/feature/../wrong"):
            with self.subTest(ref=ref), self.assertRaises(ValueError):
                self.base(ref)
        self.dirty = True
        with self.assertRaisesRegex(ValueError, "clean"):
            self.base(flow.DEVELOP)
        self.dirty = False
        self.remote[flow.DEVELOP] = PREVIOUS
        with self.assertRaisesRegex(ValueError, "changed"):
            self.base(flow.DEVELOP)

    def test_hook_requires_explicit_plan_and_matches_advertised_previous(self):
        record = f"{HEAD} {HEAD} {flow.DEVELOP} {flow.ZERO}\n".encode()
        with patch.dict(os.environ, {"XPR_BRANCH_FLOW": ""}):
            with self.assertRaises(ValueError):
                publish.verify_pre_push(Path.cwd(), record)
        with patch.dict(os.environ, {"XPR_BRANCH_FLOW": "apply", "XPR_FLOW_EXPECTED": PREVIOUS}):
            with self.assertRaisesRegex(ValueError, "advertised"):
                publish.verify_pre_push(Path.cwd(), record)
        with patch.dict(os.environ, {"XPR_BRANCH_FLOW": "apply", "XPR_FLOW_EXPECTED": flow.ZERO}), \
                patch.object(publish, "publication_commands", return_value=(self.git, {})), \
                patch.object(publish, "verify_publication_range") as gate:
            publish.verify_pre_push(Path.cwd(), record)
            gate.assert_called_once_with(self.git, {}, flow.BOOTSTRAP_BASE, HEAD)

    def test_hosted_verifier_rejects_missing_failed_and_wrong_runs(self):
        valid = dict(head_sha=HEAD, head_branch="develop", event="push", status="completed",
                     conclusion="success", path=".github/workflows/verify.yml",
                     head_repository={"full_name": "jcg-admin/XpertvPortRoku"})
        for run in (None, {**valid, "conclusion": "failure"}, {**valid, "head_sha": PREVIOUS},
                    {**valid, "path": ".github/workflows/other.yml"},
                    {**valid, "event": "pull_request"}):
            with self.subTest(run=run), patch.object(
                flow, "github_api", return_value={
                    "workflow_runs": [] if run is None else [run]}
            ), self.assertRaises(ValueError):
                flow.hosted_develop_pass(HEAD)
        with patch.object(flow, "github_api", return_value={"workflow_runs": [valid]}) as api:
            flow.hosted_develop_pass(HEAD)
            self.assertIn("head_sha=" + HEAD, api.call_args.args[0])

    def test_rest_post_requires_token_before_network(self):
        with patch.dict(os.environ, {}, clear=True), patch.object(rest, "build_opener") as opener:
            with self.assertRaisesRegex(ValueError, "XPR_GITHUB_TOKEN"):
                flow.github_api("/pulls", {"head": "feature/one"})
            opener.assert_not_called()

    def test_rest_targets_only_fixed_repository_and_sends_json(self):
        response = io.BytesIO(b'{"number":1}')
        with patch.dict(os.environ, {"XPR_GITHUB_TOKEN": "fixture-token"}, clear=True), \
                patch.object(rest, "build_opener") as opener:
            opener.return_value.open.return_value = response
            self.assertEqual(flow.github_api("/pulls", {"head": "feature/one"}), {"number": 1})
            request = opener.return_value.open.call_args.args[0]
            self.assertEqual(request.full_url,
                             "https://api.github.com/repos/jcg-admin/XpertvPortRoku/pulls")
            self.assertEqual(request.get_method(), "POST")
            self.assertEqual(json.loads(request.data), {"head": "feature/one"})
            self.assertEqual(request.unredirected_hdrs["Authorization"], "Bearer fixture-token")
            self.assertNotIn("Authorization", request.headers)
            self.assertEqual(opener.return_value.open.call_args.kwargs["timeout"], 15)

    def test_rest_denial_does_not_expose_response_body(self):
        with patch.dict(os.environ, {"XPR_GITHUB_TOKEN": "fixture-token"}, clear=True), \
                patch.object(rest, "build_opener") as opener:
            opener.return_value.open.side_effect = HTTPError(
                rest.API_ROOT, 403, "private response text", {}, None)
            with self.assertRaisesRegex(ValueError, r"\(HTTP 403\)") as error:
                rest.github_api("/pulls", {"head": "feature/one"})
            self.assertNotIn("private response text", str(error.exception))
            self.assertIsNone(opener.call_args.args[0].redirect_request(
                None, None, 302, "Found", {}, "https://example.invalid/"))

    def test_rest_refuses_arbitrary_endpoints_before_network(self):
        with patch.object(rest, "build_opener") as opener:
            with self.assertRaisesRegex(ValueError, "Unsupported"):
                rest.github_api("/../another-repository/pulls", {"head": "feature/one"})
            opener.assert_not_called()

    def test_private_path_blocks_flow_before_publication_gate(self):
        def history(*args):
            return HEAD + " " + PREVIOUS

        with patch.object(publish, "publication_changes",
                          return_value=[(".agents/private-references/book.pdf",)]), \
                patch.object(publish, "verify_publication_range") as gate:
            with self.assertRaisesRegex(ValueError, "Private path"):
                flow.verify_flow_range(history, {}, PREVIOUS, HEAD)
            gate.assert_not_called()

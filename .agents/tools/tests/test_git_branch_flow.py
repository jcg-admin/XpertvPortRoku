"""Comprueba límites de publicación y promoción sin tocar GitHub."""

import json
import os
from pathlib import Path
import subprocess
import sys
import unittest
from unittest.mock import patch, Mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import branch_flow as flow
import integrate_bundles_publish as publish

HEAD = "a" * 40
PREVIOUS = "b" * 40
FEATURE = "refs/heads/feature/video-owner"


class BranchFlowTests(unittest.TestCase):
    def setUp(self):
        self.remote = {flow.INTEGRATION: flow.BOOTSTRAP_BASE}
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

    def test_create_develop_only_from_published_integration(self):
        self.assertEqual(self.base(flow.DEVELOP), flow.BOOTSTRAP_BASE)
        self.hosted.assert_not_called()
        self.assertIn(("merge-base", "--is-ancestor", flow.BOOTSTRAP_BASE, HEAD), self.calls)

    def test_update_develop_checks_previous_remote_ancestor(self):
        self.remote[flow.DEVELOP] = PREVIOUS
        self.assertEqual(self.base(flow.DEVELOP, PREVIOUS), PREVIOUS)
        self.divergent.add((PREVIOUS, HEAD))
        with self.assertRaises(subprocess.CalledProcessError):
            self.base(flow.DEVELOP, PREVIOUS)

    def test_new_work_branch_starts_at_develop(self):
        self.remote[flow.DEVELOP] = PREVIOUS
        self.assertEqual(self.base(FEATURE), PREVIOUS)
        self.divergent.add((PREVIOUS, HEAD))
        with self.assertRaises(subprocess.CalledProcessError):
            self.base(FEATURE)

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

    def test_rejects_dirty_changed_anchor_stale_and_unsupported_refs(self):
        for ref in ("refs/heads/main", "refs/heads/work", "refs/tags/v2.0.57",
                    "refs/heads/xpr-dot-delivery", "refs/heads/feature/../wrong"):
            with self.subTest(ref=ref), self.assertRaises(ValueError):
                self.base(ref)
        self.dirty = True
        with self.assertRaisesRegex(ValueError, "clean"):
            self.base(flow.DEVELOP)
        self.dirty = False
        self.remote[flow.INTEGRATION] = PREVIOUS
        with self.assertRaisesRegex(ValueError, "anchor"):
            self.base(flow.DEVELOP)
        self.remote[flow.INTEGRATION] = flow.BOOTSTRAP_BASE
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
                subprocess, "check_output", return_value=json.dumps(
                    {"workflow_runs": [] if run is None else [run]})
            ), self.assertRaises(ValueError):
                flow.hosted_develop_pass(HEAD)
        with patch.object(subprocess, "check_output", return_value=json.dumps(
            {"workflow_runs": [valid]}
        )) as api:
            flow.hosted_develop_pass(HEAD)
            self.assertIn("head_sha=" + HEAD, api.call_args.args[0][-1])

    def test_private_path_blocks_flow_before_publication_gate(self):
        def history(*args):
            return HEAD + " " + PREVIOUS

        with patch.object(publish, "publication_changes",
                          return_value=[(".agents/private-references/book.pdf",)]), \
                patch.object(publish, "verify_publication_range") as gate:
            with self.assertRaisesRegex(ValueError, "Private path"):
                flow.verify_flow_range(history, {}, PREVIOUS, HEAD)
            gate.assert_not_called()

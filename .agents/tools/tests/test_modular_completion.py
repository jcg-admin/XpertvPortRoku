"""Pruebas de adjudicación acotada y no aditiva."""

from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import project_management_modular_completion as completion


class LoopbackCompletionTest(unittest.TestCase):
    def test_fmp4_probe_requires_body_contrast_and_local_scope(self):
        root = TOOLS.parents[1]
        path = (".agents/workspace/connection-lifecycle/runs/"
                "coord-current-scope/fmp4-loopback.json")
        completion.validate_fmp4_truncation(completion.audit.read(root, path))
        for field in ("physical", "native_video_node", "requests"):
            with self.subTest(field=field):
                report = completion.audit.read(root, path)
                report[field] = [] if field == "requests" else "PASS"
                with self.assertRaisesRegex(ValueError, "Local fMP4 fragment evidence"):
                    completion.validate_fmp4_truncation(report)


class ModularCompletionTest(unittest.TestCase):
    def setUp(self):
        self.parents = {"existing": {"Planning kind": "increment", "PBI": "PBI"}}
        self.obligations = {"XPR-COORD-OBL-NATIVE"}
        self.record = {"key": "scoped-completion", "parent": "existing", "state": "completed_local",
                       "owner": completion.OWNER, "physical": "NOT_RUN", "parent_closed": False,
                       "criterion": "criterion", "outcome": "outcome", "residual": "pending",
                       "qualification_obligation": None}

    def verify(self, items):
        with patch.object(completion, "verify_observation", return_value=("log", "rev", 4, "bright_script", "digest")):
            return completion.rows_from_records(None, items, self.parents, self.obligations)

    def test_parent_is_not_closed_or_given_acceptance(self):
        result = self.verify([self.record])
        self.assertEqual(result[0][1:3], ["existing", "completed_local"])
        self.assertEqual(result[0][12:14], ["NOT_RUN", "not_granted"])
        self.assertEqual(self.parents["existing"], {"Planning kind": "increment", "PBI": "PBI"})

    def test_block_physical_and_parent_claims(self):
        for change in ({"physical": "PASS"}, {"parent_closed": True}, {"residual": ""}):
            with self.subTest(change=change):
                with self.assertRaisesRegex(ValueError, "Invalid modular completion disposition"):
                    self.verify([dict(self.record, **change)])

    def test_pending_qualification_must_reuse_authorized_obligation(self):
        item = dict(self.record, state="awaiting_qualification")
        with self.assertRaises(ValueError):
            self.verify([item])
        item["qualification_obligation"] = "XPR-COORD-OBL-NATIVE"
        self.assertEqual(self.verify([item])[0][11], "XPR-COORD-OBL-NATIVE")

    def test_do_not_double_count_identical_execution_evidence(self):
        with self.assertRaisesRegex(ValueError, "Duplicate evidence"):
            self.verify([self.record, dict(self.record, key="same-campaign")])

    def test_git_bound_copies_do_not_count_as_separate_results(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            subprocess.run(["git", "init", "-q", directory], check=True)
            original = b'PASS {"actual":2,"expected":2,"label":"original"}\nFAILURES=0\n'
            distinct = b'PASS {"actual":3,"expected":3,"label":"distinct"}\nFAILURES=0\n'
            paths = {"original.log": original, "copied.log": original, "distinct.log": distinct}
            for path, raw in paths.items():
                (root / path).write_bytes(raw)
            completion.audit.git(root, "add", "--", *paths)
            completion.audit.git(root, "-c", "user.name=Fixture", "-c",
                                 "user.email=fixture@example.invalid", "commit", "-qm", "Fixture logs")
            revision = completion.audit.git(root, "rev-parse", "HEAD").decode().strip()

            def record(key, path):
                return dict(self.record, key=key, evidence={
                    "path": path, "sha256": completion.audit.digest(paths[path]),
                    "revision": revision, "kind": "bright_script", "passed": 1,
                })

            first = record("original-case", "original.log")
            second = record("distinct-case", "distinct.log")
            self.assertEqual(len(completion.rows_from_records(
                root, [first, second], self.parents, self.obligations
            )), 2)
            with self.assertRaisesRegex(ValueError, "Duplicate evidence"):
                completion.rows_from_records(
                    root, [first, record("copied-case", "copied.log")],
                    self.parents, self.obligations,
                )

"""Verifica la adjudicación individual sin ampliar la excepción a otros objetos."""

from pathlib import Path
import subprocess
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import git_gate as gate
from audit_historical_merge import INCIDENT


class AdjudicatedMergeTests(unittest.TestCase):
    def test_only_the_exact_object_can_use_the_decision(self):
        with patch.object(gate, "audit_adjudicated_merge") as audit:
            self.assertFalse(gate.is_adjudicated_historical_merge(
                "a" * 40, INCIDENT.author, INCIDENT.committer, INCIDENT.message))
            audit.assert_not_called()

    def test_rejects_changed_metadata_and_failed_audit(self):
        with patch.object(gate, "audit_adjudicated_merge") as audit:
            for author, committer, message in (
                ("Other", INCIDENT.committer, INCIDENT.message),
                (INCIDENT.author, "Other", INCIDENT.message),
                (INCIDENT.author, INCIDENT.committer, "Other message"),
            ):
                with self.subTest(author=author, committer=committer):
                    self.assertFalse(gate.is_adjudicated_historical_merge(
                        INCIDENT.commit, author, committer, message))
            audit.assert_not_called()
        with patch.object(gate, "audit_adjudicated_merge", side_effect=ValueError("Invalid object")):
            self.assertFalse(gate.is_adjudicated_historical_merge(
                INCIDENT.commit, INCIDENT.author, INCIDENT.committer, INCIDENT.message))

    def test_accepts_only_after_structural_audit(self):
        with patch.object(gate, "audit_adjudicated_merge", return_value={"structure": "PASS"}) as audit:
            self.assertTrue(gate.is_adjudicated_historical_merge(
                INCIDENT.commit, INCIDENT.author, INCIDENT.committer,
                INCIDENT.message + "\n"))
            audit.assert_called_once_with()

    def test_new_commit_cannot_reuse_the_historical_identity(self):
        other = "b" * 40
        record = "\0".join((INCIDENT.author, INCIDENT.committer, INCIDENT.message))
        with patch("sys.argv", ["gate", other]), patch.object(gate, "git", side_effect=[other, record]):
            self.assertEqual(gate.main(), 1)
        self.assertTrue(list(gate.check(INCIDENT.author, INCIDENT.committer, INCIDENT.message)))

    def test_real_historical_object_is_accepted_by_gate(self):
        result = subprocess.run(
            [sys.executable, "-B", str(Path(gate.__file__)), INCIDENT.commit],
            capture_output=True, text=True, check=False,
        )
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        self.assertIn("Adjudicación histórica exacta", result.stdout)


if __name__ == "__main__":
    unittest.main()

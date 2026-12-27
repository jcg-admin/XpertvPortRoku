"""Pruebas de adjudicación acotada y no aditiva."""

from pathlib import Path
import sys
import unittest
from unittest.mock import patch

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import project_management_modular_completion as completion


class ModularCompletionTest(unittest.TestCase):
    def setUp(self):
        self.parents = {"existing": {"Planning kind": "increment", "PBI": "PBI"}}
        self.obligations = {"XPR-COORD-OBL-NATIVE"}
        self.record = {"key": "scoped-completion", "parent": "existing", "state": "completed_local",
                       "owner": completion.OWNER, "physical": "NOT_RUN", "parent_closed": False,
                       "criterion": "criterion", "outcome": "outcome", "residual": "pending",
                       "qualification_obligation": None}

    def verify(self, items):
        with patch.object(completion, "verify_observation", return_value=("log", "rev", 4, "bright_script")):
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

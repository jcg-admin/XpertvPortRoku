"""Exige evidencia y orden para transiciones operativas."""

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from project_management_operational import replay


class TransitionTests(unittest.TestCase):
    def setUp(self):
        self.base = {"T": "review"}
        self.event = {"task": "T", "sequence": 1, "increment": "scope", "from": "review",
                      "to": "reviewed_residuals", "decision": "reviewed_with_residuals"}
        self.proof = {"T": "reviewed_with_residuals"}

    def test_applies_once_without_mutating_history(self):
        states, rows = replay(self.base, [self.event], self.proof)
        self.assertEqual(states["T"], "reviewed_residuals")
        self.assertEqual(rows[0][3], "review")
        self.assertEqual(self.base["T"], "review")

    def test_rejects_jump_acceptance_or_missing_evidence(self):
        for variant in (dict(self.event, sequence=2), dict(self.event, to="accepted"),
                        dict(self.event, to="documentary_qualification"),
                        dict(self.event, **{"from": "refinement"}), dict(self.event, decision="claimed")):
            with self.assertRaises(ValueError):
                replay(self.base, [variant], self.proof)
        with self.assertRaises(ValueError):
            replay(self.base, [self.event], {})

    def test_duplicate_event_cannot_be_applied(self):
        with self.assertRaises(ValueError):
            replay(self.base, [self.event, dict(self.event, sequence=2, **{"from": "reviewed_residuals"})],
                   self.proof)

    def test_rejects_no_op_even_across_increments(self):
        noop = dict(self.event, sequence=2, increment="next",
                    **{"from": "reviewed_residuals"})
        with self.assertRaisesRegex(ValueError, "Invalid operational transition"):
            replay(self.base, [self.event, noop], self.proof)

    def test_successive_increments_use_their_own_frozen_decision(self):
        next_event = dict(self.event, sequence=2, increment="second",
                          decision="documentary_verified_execution_reserved",
                          to="documentary_qualification", **{"from": "reviewed_residuals"})
        proofs = {(1, "T"): "reviewed_with_residuals", (2, "T"): "documentary_verified_execution_reserved"}
        states, rows = replay(self.base, [self.event, next_event], proofs)
        self.assertEqual(len(rows), 2)
        self.assertEqual(states["T"], "documentary_qualification")

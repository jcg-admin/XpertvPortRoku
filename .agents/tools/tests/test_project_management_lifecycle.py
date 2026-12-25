"""Impide avance por etiquetas, atajos o aceptación tácita."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from project_management_lifecycle import STAGES
from project_management_operational import replay


class LifecycleTests(unittest.TestCase):
    def make(self, code, origin, index):
        target, _, gates = STAGES[code]
        event = dict(sequence=index, task="T", increment=str(index), decision=code,
                     to=target, **{"from": origin})
        proof = {
            "disposition": code, "authority": "XPR-COORD-01",
            "scope": "documentary_deliverable", "boundary": "No product acceptance.",
            "criteria": [{"result": "met", "observation": "Measured observed result."}],
            "gates": {k: {"result": "met", "locator": "frozen.json#proof",
                          "observation": "Explicit verified control."} for k in gates},
            "residuals_in_scope": [],
            "acceptance_authority": {"verdict": "accept", "scope": "documentary_deliverable",
                                     "locator": "frozen.json#decision"},
        }
        return event, proof

    def test_complete_cycle_can_be_replayed(self):
        steps = [
            self.make(code, origin, i) for i, (code, origin) in enumerate([
                ("ready_verified", "refinement"), ("execution_started", "ready"),
                ("qualification_verified", "in_progress"),
                ("acceptance_granted", "qualification"),
            ], 1)
        ]
        events = [event for event, _ in steps]
        baseline = {"T": "refinement"}
        states, _ = replay(baseline, events, {(e["sequence"], "T"): p for e, p in steps})
        self.assertEqual(states["T"], "accepted")
        self.assertEqual(baseline["T"], "refinement")

    def test_qualification_cannot_implicitly_accept(self):
        for origin, mutation in [("review", {}), ("qualification", {"acceptance_authority": {}}),
                                 ("qualification", {"residuals_in_scope": ["Windows"]}),
                                 ("qualification", {"gates": {}})]:
            event, proof = self.make("acceptance_granted", origin, 1)
            with self.subTest(origin=origin, mutation=mutation), self.assertRaises(ValueError):
                replay({"T": origin}, [event], {"T": dict(proof, **mutation)})

    def test_dependency_must_be_satisfied_before_qualification(self):
        event, proof = self.make("qualification_verified", "blocked_dependency", 1)
        proof["dependency_resolved"] = True
        with self.assertRaisesRegex(ValueError, "predecessor"):
            replay({"T": "blocked_dependency", "P": "qualification"}, [event], {"T": proof}, {"T": ["P"]})
        self.assertEqual(
            replay({"T": "blocked_dependency", "P": "accepted"}, [event], {"T": proof}, {"T": ["P"]})[0]["T"],
            "qualification",
        )

    def test_reopening_preserves_accepted_history_and_requires_a_new_reason(self):
        event, proof = self.make("work_reopened", "accepted", 1)
        with self.assertRaisesRegex(ValueError, "reason to reopen"):
            replay({"T": "accepted"}, [event], {"T": proof})
        proof["reopening_reason"] = "A separately reproduced counterexample invalidated the accepted criterion."
        states, history = replay({"T": "accepted"}, [event], {"T": proof})
        self.assertEqual(states["T"], "refinement")
        self.assertEqual(history[0][3:6], ["accepted", "refinement", "work_reopened"])

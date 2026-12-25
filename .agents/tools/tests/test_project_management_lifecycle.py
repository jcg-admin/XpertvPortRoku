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

"""No promueve evidencia incompleta ni resultados históricos repetidos."""

import copy
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import project_management_catalog as catalogue
import project_management_nonadditive as overlap
import project_management_reconciliation as audit

ROOT = Path(__file__).resolve().parents[3]


class HistoricalCaseTests(unittest.TestCase):
    def test_rejects_an_invented_execution_revision(self):
        control = audit.read(ROOT, catalogue.CONTROL)
        raw = (ROOT / catalogue.LOG).read_bytes()
        control["comparison_execution_revision"] = "fabricated"
        with self.assertRaisesRegex(ValueError, "provenance"):
            catalogue.parse(raw, control)

    def test_rejects_case_substitution_even_with_new_digest(self):
        control = audit.read(ROOT, catalogue.CONTROL)
        raw = (ROOT / catalogue.LOG).read_bytes().replace(b"leave 1", b"foreign 1")
        control["source_sha256"] = audit.digest(raw)
        with self.assertRaisesRegex(ValueError, "oracle"):
            catalogue.parse(raw, control)

    def make_replays(self):
        def row(key, name, campaign, role):
            r = [None] * 19
            r[0], r[2], r[3], r[7], r[11:14] = (
                key, name, "PASS", "revision", ["not_adjudicated", campaign, role])
            return r

        current = [row(f"C{i}", f"case {i}", overlap.DESKTOP, "current") for i in range(78)]
        repeated = [row(f"H{i}", f"case {i}", overlap.CAMPAIGN, "overlap_not_additive")
                    for i in range(78)]
        repeated.insert(61, row("fixture", overlap.FIXTURES, overlap.CAMPAIGN, "overlap_not_additive"))
        return {"Test Cases": {"rows": [*current, *repeated]}, "Traceability Matrix": {"rows": []}}

    def test_overlap_cannot_admit_a_different_case_or_verdict(self):
        original = self.make_replays()
        verified = overlap.apply(copy.deepcopy(original))
        self.assertEqual(verified, {"matched": 78, "fixture_emissions": 1,
                                    "additional_current_executions": 0})
        for col, value in ((2, "replacement"), (3, "FAIL"), (7, "other revision")):
            mutation = copy.deepcopy(original)
            mutation["Test Cases"]["rows"][80][col] = value
            with self.assertRaisesRegex(ValueError, "overlap"):
                overlap.apply(mutation)

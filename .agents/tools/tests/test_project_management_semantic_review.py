"""Pruebas de preimagen, adjudicación documental y registro por fases."""

import copy
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import project_management as management
import project_management_reconciliation as audit
import project_management_semantic_review as review


class DocumentaryReviewTest(unittest.TestCase):
    """Restringe las afirmaciones al documento y al oráculo comprobados."""

    @classmethod
    def setUpClass(cls):
        cls.root = management.ROOT
        cls.model = management.build(cls.root)
        cls.catalog = audit.read(cls.root, audit.CONTROL)
        cls.control = audit.read(cls.root, review.REVIEW)

    def test_each_note_has_exact_knowledge_authority(self):
        _, rows, units, _ = audit.knowledge_inventory(self.root, self.catalog)
        _, applied = review.documentary_dispositions(self.root, rows, units)
        self.assertEqual({r[0] for r in applied}, {u["unit"] for u in self.control["reviews"]})
        self.assertTrue(all(r[5] == "reviewed_documentary" for r in applied))
        self.assertTrue(all(r[2] == units[r[0]]["sha256"] for r in applied))

    def test_changed_preimage_does_not_inherit_disposition(self):
        _, rows, units, _ = audit.knowledge_inventory(self.root, self.catalog)
        key = self.control["reviews"][0]["unit"]
        next(row for row in rows if row[0] == key)[9] = "changed_or_ambiguous"
        _, applied = review.documentary_dispositions(self.root, rows, units)
        actual = next(row for row in applied if row[0] == key)
        self.assertEqual(actual[5], "pending_revision_reconciliation")

    def test_retained_cases_are_not_triple_counted(self):
        sheets = self.model["sheets"]
        comparisons = sheets["Retained Phase Comparison"]["rows"]
        population = self.control["bounded_replay"]["population"]
        cases = [row for row in sheets["Test Cases"]["rows"] if row[1] == population]
        self.assertEqual(len(cases), 29)
        self.assertEqual(len(comparisons), len(cases))
        self.assertEqual({row[0] for row in comparisons}, {row[0] for row in cases})
        self.assertTrue(all(row[3:5] == ["PASS", "PASS"] for row in comparisons))

    def test_oracle_change_is_rejected(self):
        spec = self.control["bounded_replay"]
        payload = copy.deepcopy(audit.read(self.root, spec["result"]))
        result = payload["refactor"]["audio"]
        result["tests"]["T06"] = False
        result["passed"] -= 1
        with self.assertRaisesRegex(ValueError, "changed the oracle"):
            review.compare_phases(payload)

    def test_only_anchored_cases_support_retained_requirements(self):
        edges = self.model["sheets"]["Traceability Matrix"]["rows"]
        targets = {"REC-03", "REC-04"}
        actual = {(a, b) for a, relation, b, level, _ in edges
                  if relation == "VERIFIES" and level == "historical_simulation" and b in targets}
        expected = {(case, item["requirement"])
                    for case, item in self.control["bounded_replay"]["links"].items()}
        self.assertEqual(actual, expected)
        boundary = [row for row in self.model["sheets"]["Coverage Report"]["rows"]
                    if row[0] in targets]
        self.assertTrue(all(row[4] == "historical_simulation" and "nativos" in row[5]
                            for row in boundary))


if __name__ == "__main__":
    unittest.main()

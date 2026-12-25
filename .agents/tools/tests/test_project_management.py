"""Comprueba la conciliación operacional y la proyección exportada."""

import os
import sys
import unittest
from collections import Counter
from pathlib import Path
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import project_management as management


class ProjectManagementTest(unittest.TestCase):
    """Asegura que la vista no convierta evidencia en aceptación."""

    @classmethod
    def setUpClass(cls):
        cls.model = management.build(management.ROOT)

    def rows(self, sheet):
        """Devuelve la población correspondiente a la hoja."""
        return self.model["sheets"][sheet]["rows"]

    def test_historical_population_and_subset(self):
        summary = self.model["summary"]
        self.assertEqual(summary["tasks"], 108)
        self.assertEqual(summary["dispatches"], 21)
        self.assertEqual(summary["execution_states"], 96)
        self.assertEqual(summary["refinement_overlap"], 32)
        self.assertEqual(summary["evidence_references"], 725)
        documents = self.rows("Document Inventory")
        self.assertEqual(summary["document_count"], len(documents))
        self.assertEqual(summary["management_document_count"],
                         sum(row[0].startswith(management.MANAGEMENT) for row in documents))
        self.assertGreaterEqual(summary["document_count"], 239)

    def test_provenance_is_not_ownership_or_acceptance(self):
        tasks = self.rows("Task Board")
        self.assertEqual(len({row[0] for row in tasks}), len(tasks))
        self.assertEqual({row[3] for row in tasks}, {"XPR-COORD-01"})
        self.assertIn("XPR-WORKER-02", {row[7] for row in tasks})
        self.assertEqual({row[14] for row in tasks}, {"pending_review"})
        self.assertEqual({row[12] for row in self.rows("Execution Register")}, {False})

    def test_result_profiles_do_not_sum_overlapping_runs(self):
        self.assertEqual(self.model["summary"]["test_results"], {
            "Roku local": {"PASS": 352},
            "Desktop portable": {"PASS": 70, "FAIL": 1, "NOT_RUN": 42},
            "Windows/net48": {"NOT_RUN": 113},
        })
        self.assertTrue(any(
            "externally replaced path" in row[2] and row[3] == "FAIL"
            for row in self.rows("Test Cases")
        ))

    def test_checked_endpoints_and_coverage_scope(self):
        tasks = {row[0] for row in self.rows("Task Board")}
        requirements = {row[0] for row in self.rows("Candidate Catalog")}
        pbi = {row[0] for row in self.rows("Product Backlog")}
        tests = {row[0] for row in self.rows("Test Cases")}
        actions = {row[0] for row in self.rows("Action Register")}
        paths = {row[2] for row in self.rows("Evidence Register")}
        for start, relation, end, level, _ in self.rows("Traceability Matrix"):
            if relation == "VERIFIES":
                self.assertIn(start, tests)
                self.assertIn(end, requirements)
                self.assertIn(level, {"historical_simulation", "partial_source_double", "portable_direct"})
            if relation == "EVIDENCES":
                self.assertIn(start, paths)
                self.assertIn(end, tests | tasks | actions)
            if relation == "REALIZES":
                self.assertIn(start, tasks | actions)
                self.assertIn(end, pbi)
        coverage = Counter(r[4] for r in self.rows("Coverage Report"))
        self.assertGreaterEqual(coverage["historical_simulation"], 4)
        self.assertGreaterEqual(coverage["candidate_characterization"], 8)
        self.assertNotIn("not_qualified", coverage)
        self.assertEqual(coverage["observed_constraint"], 0)
        self.assertGreaterEqual(len(self.rows("Observed NFR Constraints")), 11)

    def test_reference_validation_rejects_duplicates(self):
        with self.assertRaisesRegex(ValueError, "Duplicate"):
            management.index([{"id": "example"}, {"id": "example"}])

    def test_exported_workbook(self):
        from openpyxl import load_workbook

        path = Path(os.environ.get("XPR_WORKBOOK_PATH",
            management.ROOT / management.MANAGEMENT / "project-management.xlsx"))
        with ZipFile(path) as archive:
            self.assertIsNone(archive.testzip())
        with path.open("rb") as stream:
            book = load_workbook(stream)
        self.assertEqual(list(self.model["sheets"]), book.sheetnames)
        self.assertEqual(book["Task Board"]["A6"].value, self.rows("Task Board")[0][0])
        self.assertEqual(len(book["Task Board"].tables), 1)
        self.assertEqual(book["Task Board"].freeze_panes, "A6")
        self.assertEqual(len(book["Test Cases"].data_validations.dataValidation), 1)
        self.assertTrue(book["Dashboard"]["B6"].value.startswith("=COUNTA"))
        with path.open("rb") as stream:
            cached = load_workbook(stream, data_only=True)
        dashboard = cached["Dashboard"]
        self.assertEqual(dashboard["B6"].value, 108)
        self.assertEqual(dashboard["B24"].value, 725)
        self.assertEqual([dashboard[f"B{row}"].value for row in range(29, 34)],
                         [352, 70, 1, 42, 113])
        self.assertFalse(any(
            cell.data_type == "e"
            for sheet in cached for cell in sheet._cells.values()
        ))


if __name__ == "__main__":
    unittest.main()

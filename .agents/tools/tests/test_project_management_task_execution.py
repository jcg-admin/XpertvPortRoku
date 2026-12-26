"""Evita convertir evidencia histórica en ejecución actual."""

from pathlib import Path
import sys
import unittest

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))

import project_management as management
import project_management_task_execution as projection


class TaskExecutionCutoffTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.model = management.build(TOOLS.parents[1])
        spec = cls.model["sheets"]["Task Board"]
        cls.rows = {row[0]: dict(zip(spec["headers"], row, strict=True)) for row in spec["rows"]}

    def test_existing_tasks_are_not_duplicated_or_reassigned(self):
        self.assertEqual(len(self.rows), 108)
        self.assertEqual(sum(self.model["summary"]["task_execution_at_cutoff"].values()), 108)
        self.assertEqual({row["Current owner"] for row in self.rows.values()}, {"XPR-COORD-01"})

    def test_local_c06_execution_does_not_grant_acceptance(self):
        row = self.rows[projection.C06]
        self.assertEqual(row["Acceptance scope"], None)
        self.assertIn("cualificación pendiente", row["Effective disposition"])
        self.assertIn("no bloquea ingeniería local", row["Blocker at cutoff"])
        count = self.model["summary"]["roku_legacy_python_paths"]
        self.assertIn(f"{count} rutas Python", row["Verified progress at cutoff"])

    def test_historical_progress_is_not_claimed_as_active(self):
        row = self.rows["XPR-TSK-ASIS-C01-01"]
        self.assertEqual(row["Current operational state"], "in_progress")
        self.assertEqual(row["Work at cutoff"], "sin ejecución nueva verificada")


if __name__ == "__main__":
    unittest.main()

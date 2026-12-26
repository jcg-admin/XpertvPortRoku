"""Comprueba límites, autoridades y proyección del backlog modular."""

import json
from pathlib import Path
import sys
import unittest

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import project_management_modular_backlog as modular

ROOT = TOOLS.parents[1]
PBIS = {"XPR-PBI-ASIS-" + unit for unit in ("C06", "D02", "D04", "D05", "R01", "R02", "R03", "R04", "R05", "Q03")}
TASKS = {f"XPR-TSK-ASIS-{unit}-{ordinal:02d}": f"XPR-PBI-ASIS-{unit}"
         for unit in ("C06", "D02", "D04", "D05", "R01", "R02", "R03", "R04", "R05", "Q03")
         for ordinal in range(1, 10)}



class ModularBacklogTest(unittest.TestCase):
    def setUp(self):
        self.plan = json.loads((ROOT / modular.SOURCE).read_text())

    def rows(self):
        return modular.validated_rows(self.plan, PBIS, TASKS)

    def test_separate_initial_population(self):
        rows = self.rows()
        self.assertEqual(sum(row[16] == "workstream" for row in rows), 8)
        self.assertEqual(sum(row[16] == "increment" for row in rows), 26)
        self.assertEqual(len({row[0] for row in rows}), 34)
        self.assertEqual({row[1] for row in rows}, {"roku", "desktop"})
        self.assertEqual(sum(row[7] == "queued" and row[16] == "increment" for row in rows)
                         + sum(row[7] == "in_progress" and row[16] == "increment" for row in rows), 26)
        self.assertEqual({row[13] for row in rows}, {"not_granted"})

    def test_rejects_reported_progress_without_evidence(self):
        self.plan["items"][0]["evidence"] = []
        with self.assertRaisesRegex(ValueError, "Invalid modular evidence"):
            self.rows()

    def test_rejects_an_unassigned_active_increment(self):
        self.plan["items"][0]["executor_scope"] = "owner_pending_assignment"
        with self.assertRaisesRegex(ValueError, "Invalid modular ownership"):
            self.rows()

    def test_rejects_implicit_acceptance(self):
        self.plan["items"][0]["acceptance"] = "granted"
        with self.assertRaisesRegex(ValueError, "Invalid modular task"):
            self.rows()

    def test_rejects_mismatched_historical_task(self):
        self.plan["items"][0]["parent_task"] = "XPR-TSK-ASIS-D02-02"
        with self.assertRaisesRegex(ValueError, "Invalid modular task"):
            self.rows()

    def test_rejects_cycles(self):
        first = self.plan["items"][0]
        first["dependencies"] = ["playback-track-controls"]
        with self.assertRaisesRegex(ValueError, "Cyclic modular dependency"):
            self.rows()

    def test_rejects_runtime_dependence_on_desktop(self):
        self.plan["items"][0]["dependencies"] = ["desktop-source-layout"]
        with self.assertRaisesRegex(ValueError, "Roku cannot require Desktop"):
            self.rows()

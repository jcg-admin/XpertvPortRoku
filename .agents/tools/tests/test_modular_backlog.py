"""Comprueba límites, autoridades y proyección del backlog modular."""

import json
from pathlib import Path
import sys
import unittest

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import project_management_modular_backlog as modular

ROOT = TOOLS.parents[1]
PBIS = {"XPR-PBI-ASIS-" + unit for unit in ("C06", "D02", "D05")}
TASKS = {f"XPR-TSK-ASIS-{unit}-{ordinal}": f"XPR-PBI-ASIS-{unit}"
         for unit, ordinal in (("C06", "01"), ("D02", "02"), ("D05", "02"))}


class ModularBacklogTest(unittest.TestCase):
    def setUp(self):
        self.plan = json.loads((ROOT / modular.SOURCE).read_text())

    def rows(self):
        return modular.validated_rows(self.plan, PBIS, TASKS)

    def test_separate_initial_population(self):
        rows = self.rows()
        self.assertEqual(len(rows), 8)
        self.assertEqual({row[1] for row in rows}, {"roku", "desktop"})
        self.assertEqual(sum(row[7] == "queued" for row in rows), 6)
        self.assertEqual(sum(row[7] == "in_progress" for row in rows), 2)
        self.assertEqual({row[13] for row in rows}, {"not_granted"})

    def test_rejects_reported_progress_without_evidence(self):
        self.plan["items"][0]["evidence"] = []
        with self.assertRaisesRegex(ValueError, "Invalid modular evidence"):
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

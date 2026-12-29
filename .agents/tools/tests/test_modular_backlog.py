"""Comprueba límites, autoridades y proyección del backlog modular."""

from collections import Counter
from copy import deepcopy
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

    def assert_projection_matches(self, rows):
        expected = Counter((item["key"], item["product"], item["kind"],
                            item["group"], item["state"])
                           for item in self.plan["items"])
        actual = Counter((row[0], row[1], row[16], row[17], row[7]) for row in rows)
        self.assertEqual(actual, expected)
        self.assertEqual(len({row[0] for row in rows}), len(rows))
        self.assertEqual({row[16] for row in rows}, {"workstream", "increment"})
        self.assertEqual({row[1] for row in rows}, {"roku", "desktop"})

    def test_separate_modular_population_and_archived_scope(self):
        rows = self.rows()
        self.assert_projection_matches(rows)
        archived = {row[0] for row in rows if row[7] == "archived" and row[16] == "increment"}
        self.assertEqual(archived, {"installer-package-authority", "installer-retirement-state"})
        for item in self.plan["items"]:
            if item["key"] in archived:
                self.assertTrue(all((ROOT / evidence).is_file() for evidence in item["evidence"]))
        self.assertEqual({row[13] for row in rows}, {"not_granted"})

    def test_accepts_new_tracked_increment_without_count_edits(self):
        source = next(item for item in self.plan["items"]
                      if item["kind"] == "increment" and item["state"] == "queued")
        new_item = deepcopy(source)
        new_item["key"] = "verify-canonical-projection"
        self.plan["items"].append(new_item)
        self.assert_projection_matches(self.rows())

    def test_projection_rejects_lost_duplicated_or_misclassified_row(self):
        rows = self.rows()
        misclassified = list(rows[0])
        misclassified[16] = "increment" if rows[0][16] == "workstream" else "workstream"
        for projection in (rows[1:], rows + rows[:1], [misclassified, *rows[1:]]):
            with self.subTest(rows=len(projection)), self.assertRaises(AssertionError):
                self.assert_projection_matches(projection)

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
        items = {item["key"]: item for item in self.plan["items"]}
        source = "playback-source-recovery"
        tracks = "playback-track-controls"
        items[source]["dependencies"] = [tracks]
        items[tracks]["dependencies"] = [source]
        with self.assertRaisesRegex(ValueError, "Cyclic modular dependency"):
            self.rows()

    def test_rejects_runtime_dependence_on_desktop(self):
        self.plan["items"][0]["dependencies"] = ["desktop-source-layout"]
        with self.assertRaisesRegex(ValueError, "Roku cannot require Desktop"):
            self.rows()

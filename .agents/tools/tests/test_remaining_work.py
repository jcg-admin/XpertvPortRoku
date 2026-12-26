"""Prueba proyección consolidada sin reaperturas ni conteos duplicados."""

from pathlib import Path
import sys
import unittest

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
from project_management_remaining_work import apply


def sheet(rows):
    return {"headers": list(rows[0]), "rows": [list(r.values()) for r in rows]}


class RemainingWorkTest(unittest.TestCase):
    def setUp(self):
        self.summary = {"modular_backlog": {"workstreams": 1}}
        tasks = [
            {"Task ID": f"T{index}", "Title": "Task", "Current operational state":
             "accepted" if index != 0 else "review", "Current owner": "Coord", "Priority": "P0",
             "PBI": "PBI", "Dependencies": "", "Acceptance criteria": "criteria",
             "Evidence refs": "", "Next action": "next", "Source": "source"}
            for index in range(108)]
        row = {"Work key": "work-1", "Planning kind": "increment", "Task": "Task", "State": "queued",
               "Owner": "Coord", "Executor": "Coord", "Priority": "P0", "PBI": "PBI",
               "Modular dependencies": "", "Done criteria": "criteria", "Test": "test",
               "Evidence": "", "Disposition": "queued", "Context": "file",
               "Historical parent task": "T1", "Source": "source"}
        modular = [row, dict(row, **{"Work key": "group-1", "Planning kind": "workstream"})]
        actions = [
            {"ID": f"XPR-COORD-OBL-{name}", "Topic": name,
             "State": "accepted" if name == "DOC" else "qualification", "Owner": "Coord",
             "PBI": "PBI", "Acceptance": "criterion", "Source": "source",
             "Next action": "next", "Record kind": "direct_obligation"}
            for name in ("DOC", "D05", "D02-R02", "PROFILES", "NATIVE")]
        self.sheets = {"Task Board": sheet(tasks), "Action Register": sheet(actions),
                       "Modular Backlog": sheet(modular), "Traceability Matrix": {"rows": []}}

    def test_scope_projection_does_not_reopen_accepted_items(self):
        apply(None, self.sheets, self.summary)
        rows = self.sheets["Remaining Work"]["rows"]
        self.assertEqual([row[0] for row in rows],
                         ["historical_open", "modular_increment"] + ["qualification_scope"] * 4)
        self.assertEqual([row[1] for row in rows[:2]], ["T0", "work-1"])
        self.assertNotIn("XPR-COORD-OBL-DOC", [row[1] for row in rows])
        self.assertEqual(self.sheets["Traceability Matrix"]["rows"][0][2], "T1")
        self.assertEqual(len(self.sheets["Task Board"]["rows"]), 108)

    def test_duplicate_authority_fails_closed(self):
        actions = self.sheets["Action Register"]["rows"]
        actions.append(actions[0][:])
        with self.assertRaisesRegex(ValueError, "Duplicate ID"):
            apply(None, self.sheets, self.summary)

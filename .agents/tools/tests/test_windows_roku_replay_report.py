"""Proyecta una repetición reportada sin adjudicar aserciones ausentes."""
import sys
from pathlib import Path
import unittest

TOOLS = Path(__file__).resolve().parents[1]
ROOT = TOOLS.parents[1]
sys.path.insert(0, str(TOOLS))
import project_management_native_qualification as native


class WindowsRokuReplayReportTests(unittest.TestCase):
    def test_incomplete_report_is_separate_and_nonadditive(self):
        sheets = {"Traceability Matrix": {"rows": []}}
        summary = {"audit_populations": {"kit_executed": 120},
                   "windows_roku_synthetic_media": {"formats_pass": 4}}
        native.apply_windows_roku_replay_report(ROOT, sheets, summary)
        actual = summary["windows_roku_replay_reported"]
        self.assertEqual(actual["pass_reported"], 182)
        self.assertEqual(actual["assertions_not_emitted"], 180)
        self.assertEqual(actual["functional_failures_confirmed"], 0)
        self.assertEqual(actual["assertions_added"], 0)
        self.assertEqual(summary["audit_populations"], {"kit_executed": 120})
        self.assertEqual(summary["windows_roku_synthetic_media"], {"formats_pass": 4})
        self.assertEqual(len(sheets["Traceability Matrix"]["rows"]), 1)

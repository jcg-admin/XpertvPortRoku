"""Separa Windows multimedia de los arneses Desktop y Roku físico."""
from pathlib import Path
import sys
import unittest

TOOLS = Path(__file__).resolve().parents[1]
ROOT = TOOLS.parents[1]
sys.path.insert(0, str(TOOLS))
import project_management_native_qualification as native


class WindowsRokuMediaProjectionTests(unittest.TestCase):
    def test_applies_exact_cohort_without_incrementing_other_populations(self):
        sheets = {"Traceability Matrix": {"rows": []}}
        summary = {"audit_populations": {"kit_executed": 120},
                   "windows_desktop_automated": {"native_harness_pass": 40}}
        native.apply_windows_roku_media(ROOT, sheets, summary)
        entry = summary["windows_roku_synthetic_media"]
        self.assertEqual(entry["revision"], "7b58ca63303d3269d218d1db26f7876a247f827b")
        self.assertEqual((entry["formats_pass"], entry["http_requests"]), (4, 55))
        self.assertEqual(entry["roku_physical"], "NOT_RUN")
        self.assertFalse(entry["product_acceptance"])
        self.assertEqual(summary["audit_populations"], {"kit_executed": 120})
        self.assertEqual(summary["windows_desktop_automated"], {"native_harness_pass": 40})
        self.assertEqual(len(sheets["Traceability Matrix"]["rows"]), 1)

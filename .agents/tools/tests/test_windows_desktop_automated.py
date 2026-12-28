"""Mantiene separada la primera ejecución automatizada de Bridge."""
import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import project_management_native_qualification as native


class WindowsAutomatedProjectionTests(unittest.TestCase):
    def test_automated_run_does_not_add_to_existing_native_campaign(self):
        path = "doc/project-management/planning/quality/windows-desktop-automated.json"
        with TemporaryDirectory() as tmp:
            root = Path(tmp)
            sheets = {"Traceability Matrix": {"rows": []}}
            summary = {"audit_populations": {"kit_executed": 120},
                       "windows_desktop_resume": {"native_harness_pass": 28}}
            native.apply_windows_desktop_automated(root, sheets, summary)
            self.assertEqual(sheets["Traceability Matrix"]["rows"], [])
            payload = native.audit.git(TOOLS.parents[1], "show", f"{native.AUTOMATED_AUTHORITY}:{path}")
            target = root / path
            target.parent.mkdir(parents=True)
            target.write_bytes(payload)
            with patch.object(native.audit, "git", return_value=payload):
                native.apply_windows_desktop_automated(root, sheets, summary)
                automated = summary["windows_desktop_automated"]
                self.assertEqual(automated["native_harness_pass"], 40)
                self.assertEqual(automated["prior_historical_cases_counted_again"], 0)
                self.assertFalse(automated["product_acceptance"])
                self.assertEqual(summary["windows_desktop_resume"]["native_harness_pass"], 28)
                self.assertEqual(summary["audit_populations"]["kit_executed"], 120)
                changed = json.loads(payload)
                changed["checks"]["listener"]["exit_code"] = 1
                target.write_text(json.dumps(changed), encoding="utf-8")
                with self.assertRaisesRegex(ValueError, "committed bytes"):
                    native.apply_windows_desktop_automated(root, sheets, summary)

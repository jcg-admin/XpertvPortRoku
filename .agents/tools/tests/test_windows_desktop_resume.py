"""Conserva separadas la recepción parcial y su complemento Windows."""
import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import project_management_native_qualification as native


class WindowsResumeProjectionTests(unittest.TestCase):
    def test_resume_does_not_add_to_existing_native_campaign(self):
        path = "doc/project-management/planning/quality/windows-desktop-resume.json"
        with TemporaryDirectory() as tmp:
            root = Path(tmp)
            sheets = {"Traceability Matrix": {"rows": []}}
            summary = {"audit_populations": {"kit_executed": 120},
                       "windows_desktop_partial": {"listener_state": "INCOMPLETE"}}
            native.apply_windows_desktop_resume(root, sheets, summary)
            self.assertEqual(sheets["Traceability Matrix"]["rows"], [])
            payload = native.audit.git(TOOLS.parents[1], "show", f"{native.RESUME_AUTHORITY}:{path}")
            target = root / path
            target.parent.mkdir(parents=True)
            target.write_bytes(payload)
            with patch.object(native.audit, "git", return_value=payload):
                native.apply_windows_desktop_resume(root, sheets, summary)
                resume = summary["windows_desktop_resume"]
                self.assertEqual(resume["native_harness_pass"], 28)
                self.assertEqual(resume["successor"], "REVALIDATION_REQUIRED")
                self.assertFalse(resume["product_acceptance"])
                self.assertEqual(summary["windows_desktop_partial"]["listener_state"], "INCOMPLETE")
                self.assertEqual(summary["audit_populations"]["kit_executed"], 120)
                changed = json.loads(payload)
                changed["checks"]["listener"]["exit_code"] = 1
                target.write_text(json.dumps(changed), encoding="utf-8")
                with self.assertRaisesRegex(ValueError, "committed bytes"):
                    native.apply_windows_desktop_resume(root, sheets, summary)

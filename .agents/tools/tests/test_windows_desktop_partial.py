"""Proyecta evidencia parcial sin promover la ejecución nativa."""

import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import project_management_native_qualification as native


class PartialWindowsEvidenceTests(unittest.TestCase):
    def test_partial_scope_and_rejection_of_changed_receipt(self):
        archive = "doc/project-management/planning/quality/windows-desktop-partial.json"
        original = native.audit.git(TOOLS.parents[1], "show", f"94c38f3e:{archive}")
        with TemporaryDirectory() as tmp:
            root = Path(tmp)
            receipt = root / archive
            receipt.parent.mkdir(parents=True)
            sheets = {"Traceability Matrix": {"rows": []}}
            summary = {"audit_populations": {"kit_executed": 120}}
            native.apply_windows_desktop_partial(root, sheets, summary)
            self.assertEqual(sheets["Traceability Matrix"]["rows"], [])
            receipt.write_bytes(original)
            with patch.object(native.audit, "git", return_value=original):
                native.apply_windows_desktop_partial(root, sheets, summary)
                observed = summary["windows_desktop_partial"]
                self.assertEqual(observed["listener_state"], "INCOMPLETE")
                self.assertEqual(observed["listener_pass_labels_observed"], 9)
                self.assertFalse(observed["product_acceptance"])
                self.assertEqual(summary["audit_populations"]["kit_executed"], 120)
                self.assertEqual(len(sheets["Traceability Matrix"]["rows"]), 1)
                changed = json.loads(original)
                changed["checks"]["listener"]["state"] = "PASS"
                receipt.write_text(json.dumps(changed), encoding="utf-8")
                with self.assertRaisesRegex(ValueError, "committed bytes"):
                    native.apply_windows_desktop_partial(root, sheets, summary)

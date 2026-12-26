"""Distingue la campaña histórica de la ruta activa del compilador."""
from pathlib import Path
import sys
import unittest

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))

import project_management_native_qualification as native


class NativeCompilerBindingTest(unittest.TestCase):
    def test_keeps_original_campaign_after_explicit_locator_change(self):
        root = TOOLS.parents[1]
        if not (root / ".agents/tools/desktop_source_layout.py").is_file():
            self.skipTest("The new source locator is not integrated")
        report, cases = native.verify_campaign(root)
        self.assertEqual(report["revision"], native.BASE)
        self.assertEqual(len(cases), 120)
        self.assertEqual({verdict for verdict, _ in cases}, {"PASS"})

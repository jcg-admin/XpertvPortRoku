"""Distingue la campaña histórica de la ruta activa del compilador."""
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))

import project_management_native_qualification as native


class NativeCompilerBindingTest(unittest.TestCase):
    def test_keeps_original_campaign_after_explicit_locator_change(self):
        root = TOOLS.parents[1]
        if not (root / ".agents/tools/desktop_source_layout.py").is_file():
            self.skipTest("The new source locator is not integrated")
        with patch.object(native, "historical_desktop_bytes", create=True,
                          side_effect=AssertionError("Campaign read active Desktop inputs")):
            report, cases = native.verify_campaign(root)
        self.assertEqual(report["revision"], native.BASE)
        self.assertEqual(len(cases), 120)
        self.assertEqual({verdict for verdict, _ in cases}, {"PASS"})


    def test_rejects_changed_historical_compiler_input(self):
        root = TOOLS.parents[1]
        original_git = native.audit.git

        def git(repo, *args):
            if args == ("show", f"{native.BASE}:{native.SOURCE}XuperTvBridge.cs"):
                return b"incorrect archived input"
            return original_git(repo, *args)

        with patch.object(native.audit, "git", side_effect=git):
            with self.assertRaisesRegex(ValueError, "Historical compiler input changed"):
                native.verify_campaign(root)

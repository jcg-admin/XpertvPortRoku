"""Contratos de fuente para identidad e ingreso de recursos Desktop."""

from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[3] / "xupertv-desktop"


class BridgeDesktopProductIdentityTest(unittest.TestCase):
    def test_bridge_title_comes_from_its_assembly_without_protocol_changes(self):
        source = (ROOT / "bridge/XuperTvBridge.cs").read_text(encoding="utf-8")
        self.assertIn('this.Text = "XuperTV Bridge', source)
        self.assertIn("typeof(BridgeForm).Assembly.GetName().Version", source)
        self.assertNotIn("v47 Edición Manguangua", source)
        for preserved in ("wastrike", "XuperTV-Puente-PC", "X-XuperTV-Sid"):
            self.assertIn(preserved, source)

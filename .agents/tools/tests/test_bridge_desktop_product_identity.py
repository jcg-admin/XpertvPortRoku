"""Contratos de fuente para identidad e ingreso de recursos Desktop."""

from pathlib import Path
import unittest


REPO = Path(__file__).resolve().parents[3]
ROOT = REPO / "xupertv-desktop"


class BridgeDesktopProductIdentityTest(unittest.TestCase):
    def test_bridge_title_comes_from_its_assembly_without_protocol_changes(self):
        source = (ROOT / "bridge/XuperTvBridge.cs").read_text(encoding="utf-8")
        self.assertIn('this.Text = "XuperTV Bridge', source)
        self.assertIn("typeof(BridgeForm).Assembly.GetName().Version", source)
        self.assertNotIn("v47 Edición Manguangua", source)
        for preserved in ("XuperTV-Puente-PC", "X-XuperTV-Sid"):
            self.assertIn(preserved, source)

    def test_bridge_shows_three_part_version_and_keeps_credit_in_notice(self):
        source = (ROOT / "bridge/XuperTvBridge.cs").read_text(encoding="utf-8")
        notice = (REPO / "NOTICE.txt").read_text(encoding="utf-8")
        self.assertIn("typeof(BridgeForm).Assembly.GetName().Version.ToString(3)", source)
        self.assertIn('Text = "Versión " + productVersion', source)
        self.assertNotIn("Crédito histórico", source)
        self.assertNotIn("wastrike", source)
        self.assertIn("La interfaz histórica de Bridge", notice)
        self.assertIn("wastrike", notice)

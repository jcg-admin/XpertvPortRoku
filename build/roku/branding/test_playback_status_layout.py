"""Verify the status and hint use separate bounded OSD rows."""

import unittest
import xml.etree.ElementTree as ET
from pathlib import Path

COMPONENTS = Path(__file__).resolve().parents[3] / "xupertv-lib/src/components/VideoPlayer"


def bounds(node):
    x, y = map(int, node.get("translation", "[0,0]").strip("[]").split(","))
    return x, y, x + int(node.get("width")), y + int(node.get("height"))


class PlaybackStatusLayoutTest(unittest.TestCase):
    def setUp(self):
        self.overlay = ET.parse(COMPONENTS / "PlaybackStatusOverlay.xml")
        self.panel = self.overlay.find("./children/Rectangle")
        self.message = self.overlay.find(".//Label[@id='statusLabel']")
        self.hint = self.overlay.find(".//Label[@id='hintLabel']")

    def test_rows_do_not_overlap(self):
        self.assertLessEqual(bounds(self.message)[3] + 4, bounds(self.hint)[1])

    def test_rows_preserve_padding(self):
        _, _, width, height = bounds(self.panel)
        mx, my, mr, mb = bounds(self.message)
        hx, hy, hr, hb = bounds(self.hint)
        self.assertGreaterEqual(mx, 16)
        self.assertGreaterEqual(hx, 16)
        self.assertLessEqual(mr, width - 16)
        self.assertLessEqual(hr, width - 16)
        self.assertGreaterEqual(my, 6)
        self.assertLessEqual(hb, height - 6)

    def test_existing_center_and_contract_are_preserved(self):
        self.assertEqual(bounds(self.panel), (0, 0, 480, 78))
        view = ET.parse(COMPONENTS / "VideoPlayer.xml")
        status = view.find(".//PlaybackStatusOverlay[@id='playbackStatus']")
        self.assertEqual(status.get("translation"), "[720, 590]")
        self.assertEqual(status.get("visible"), "false")
        aliases = {f.get("id"): f.get("alias") for f in self.overlay.findall("./interface/field")}
        self.assertEqual(aliases, {"message": "statusLabel.text", "hint": "hintLabel.text"})
        for label in (self.message, self.hint):
            self.assertEqual(label.get("horizAlign"), "center")
            self.assertEqual(label.get("vertAlign"), "center")
        self.assertEqual(self.hint.get("color"), "0xA4DEFFFF")


if __name__ == "__main__":
    unittest.main()

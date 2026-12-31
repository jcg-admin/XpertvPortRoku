"""Protege la correspondencia de la UI con la identidad visual aprobada."""

import re
import unittest
import xml.etree.ElementTree as ET

from render_assets import ROOT

LIBRARY = ROOT / "xupertv-lib/src"
HOST = ROOT / "xupertv-app/src"
CHANNEL = LIBRARY if LIBRARY.is_dir() else ROOT / "xupertv-roku"
OVERLAY = ("components/VideoPlayer/PlaybackStatusOverlay.xml"
           if CHANNEL == LIBRARY else "components/PlaybackStatusOverlay.xml")


def color(values, name):
    match = re.search(rf'^function {name}\(\).*?return "(0x[0-9A-Fa-f]{{8}})"', values, re.MULTILINE)
    if not match:
        raise ValueError(f"Missing theme token: {name}")
    return match[1].upper()


def luminance(rgb):
    linear = []
    for channel in rgb:
        value = channel / 255
        linear.append(value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4)
    return sum(weight * value for weight, value in zip((0.2126, 0.7152, 0.0722), linear))


def contrast(text, background):
    levels = sorted(luminance(bytes.fromhex(value[2:8])) for value in (text, background))
    return (levels[1] + 0.05) / (levels[0] + 0.05)


class InterfacePaletteTest(unittest.TestCase):
    def test_shared_theme_matches_approved_blue_roles(self):
        values = (CHANNEL / "source/VisualTheme.brs").read_text(encoding="utf-8")
        expected = {
            "THEME_BG": "0X081321FF",
            "THEME_SURFACE": "0X101F38EB",
            "ThemeSecondarySurfaceColor": "0X142A46F2",
            "THEME_RAIL": "0X081321E8",
            "THEME_ACCENT": "0X174D76FF",
            "THEME_ACCENT_LT": "0XA4DEFFFF",
            "THEME_GOLD": "0X9BC6E8FF",
            "THEME_GREEN": "0X34D399FF",
            "THEME_ERR_ICON": "0XFF5A6EFF",
        }
        for name, expected_color in expected.items():
            with self.subTest(role=name):
                self.assertEqual(color(values, name), expected_color)
        self.assertGreaterEqual(contrast(color(values, "THEME_TEXT"), color(values, "THEME_ACCENT")), 4.5)

    def test_bootstrap_and_status_overlay_follow_the_brand(self):
        manifest = ((HOST if CHANNEL == LIBRARY else CHANNEL) / "manifest").read_text(encoding="utf-8")
        self.assertIn("splash_color=#081321", manifest.splitlines())
        scenes = [CHANNEL / name for name in ("components/MainScene.xml", "components/MainScene/MainScene.xml") if (CHANNEL / name).is_file()]
        self.assertEqual(len(scenes), 1)
        scene = ET.parse(scenes[0])
        self.assertEqual(scene.find(".//Rectangle[@id='background']").get("color"), "0x081321FF")
        status = ET.parse(CHANNEL / OVERLAY)
        border = status.find(".//Rectangle[@height='3']").get("color")
        hint = status.find(".//Label[@id='hintLabel']").get("color")
        self.assertEqual(border, "0x39BBFFFF")
        self.assertEqual(hint, "0xA4DEFFFF")

    def test_foreground_components_do_not_use_the_retired_purple(self):
        for name in ("HomeScreen/HomeScreen.brs", "VideoPlayer/VideoPlayer.xml"):
            source = (CHANNEL / "components" / name).read_text(encoding="utf-8").upper()
            with self.subTest(component=name):
                self.assertNotIn("0X1C1433", source)
                self.assertNotIn("#4F01A3", source)

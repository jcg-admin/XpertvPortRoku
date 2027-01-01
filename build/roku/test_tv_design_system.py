"""Verifica los contratos visuales de los recursos productivos."""
import re
import struct
import unittest
from pathlib import Path
from xml.etree import ElementTree

ROOT = Path(__file__).resolve().parents[2]
LIBRARY = ROOT / "xupertv-lib/src"
MASTERS = ROOT / "build/roku/branding/icons"
ICONS = (
    "list", "menu", "back", "fullscreen", "star_gold", "star_dark",
    "star_white", "star_outline", "play", "pause", "seek_back",
    "seek_forward", "episodes", "audio", "subtitles", "categories", "lock",
)


def rgb(value):
    return tuple(int(value[index:index + 2], 16) / 255 for index in (0, 2, 4))


def luminance(values):
    return sum(weight * (value / 12.92 if value <= 0.04045 else
                         ((value + .055) / 1.055) ** 2.4)
               for weight, value in zip((.2126, .7152, .0722), values))


def contrast(first, second):
    levels = sorted((luminance(first), luminance(second)))
    return (levels[1] + .05) / (levels[0] + .05)


class TelevisionDesignSystemTest(unittest.TestCase):
    def setUp(self):
        source = (LIBRARY / "source/VisualTheme.brs").read_text()
        self.tokens = dict(re.findall(
            r'function (\w+)\(\).*?return "0x([0-9A-F]{8})"', source))

    def test_text_and_focus_contrast_over_composited_surface(self):
        # Worst-case white backdrop for this dark translucent surface.
        for surface in ("THEME_SURFACE", "ThemeSecondarySurfaceColor", "THEME_RAIL"):
            value = self.tokens[surface]
            alpha = int(value[6:], 16) / 255
            background = tuple(value * alpha + (1 - alpha)
                               for value in rgb(value))
            for text in ("THEME_TEXT", "THEME_MUTED", "THEME_MUTED2", "THEME_GOLD"):
                with self.subTest(surface=surface, text=text):
                    self.assertGreaterEqual(contrast(rgb(self.tokens[text]), background), 4.5)
            self.assertGreaterEqual(contrast(rgb(self.tokens["ThemeFocusColor"]), background), 3)

    def test_shared_focus_uses_semantic_blue_token(self):
        focus = rgb(self.tokens["ThemeFocusColor"])
        self.assertGreater(focus[2], focus[0])
        self.assertLess(focus[2] - focus[1], .35)
        declaration = ElementTree.parse(LIBRARY / "components/FocusFrame/FocusFrame.xml")
        for edge in declaration.findall(".//Rectangle"):
            self.assertEqual(edge.attrib["color"], "0x" + self.tokens["ThemeFocusColor"])
        self.assertIn("ThemeFocusColor()", (LIBRARY / "components/FocusFrame/FocusFrame.brs").read_text())

    def test_favorite_accent_is_blue_and_legible_with_dark_text(self):
        selected = rgb(self.tokens["THEME_GOLD"])
        self.assertGreater(selected[2], selected[0])
        self.assertGreaterEqual(contrast(selected, rgb(self.tokens["THEME_BG"])), 4.5)

    def test_favorite_svg_state_is_legible_over_focus_and_selected_surface(self):
        outline = ElementTree.parse(MASTERS / "star_outline.svg").getroot()[0]
        filled = ElementTree.parse(MASTERS / "star_gold.svg").getroot()[0]
        self.assertEqual(outline.get("fill"), "none")
        self.assertEqual(outline.get("stroke"), "#" + self.tokens["THEME_TEXT"][:6])
        self.assertEqual(filled.get("fill"), "#" + self.tokens["THEME_GOLD"][:6])
        for color in (outline.get("stroke"), filled.get("fill")):
            self.assertGreaterEqual(
                contrast(rgb(color[1:]), rgb(self.tokens["THEME_ACCENT"])), 3)
        surface = self.tokens["ThemeSecondarySurfaceColor"]
        alpha = int(surface[6:], 16) / 255
        backdrop = tuple(value * alpha + (1 - alpha) for value in rgb(surface))
        self.assertGreaterEqual(contrast(rgb(filled.get("fill")[1:]), backdrop), 3)

    def test_icon_source_and_runtime_derivatives(self):
        for name in ICONS:
            with self.subTest(icon=name):
                svg = ElementTree.parse(MASTERS / f"{name}.svg")
                root = svg.getroot()
                self.assertEqual(root.attrib["viewBox"], "0 0 24 24")
                self.assertFalse(any("href" in key for node in root.iter()
                                     for key in node.attrib))
                png = (LIBRARY / "images/ui" / f"{name}.png").read_bytes()
                self.assertEqual(png[:8], b"\x89PNG\r\n\x1a\n")
                expected = 96 if name == "lock" else 64
                self.assertEqual(struct.unpack(">IIBB", png[16:26]),
                                 (expected, expected, 8, 6))

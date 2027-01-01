"""Geometría XML de controles VOD y sus indicadores; no prueba foco nativo."""
import ast
from pathlib import Path
import unittest
from xml.etree import ElementTree as ET


ROOT = Path(__file__).resolve().parents[2]
PLAYER = ROOT / "xupertv-lib/src/components/VideoPlayer"


def bounds(node):
    x, y = ast.literal_eval(node.get("translation"))
    return x, y, x + int(node.get("width")), y + int(node.get("height"))


class VodControlOverlayTest(unittest.TestCase):
    def setUp(self):
        self.osd = ET.parse(PLAYER / "VideoPlayer.xml").find(".//Group[@id='osd']")

    def node(self, name):
        result = self.osd.find(f".//*[@id='{name}']")
        self.assertIsNotNone(result, name)
        return result

    def test_integrated_panel_and_rows_stay_inside_safe_region(self):
        panel = self.node("vodControlsPanel")
        self.assertEqual(panel.get("color"), "0x081321F0")
        px, py, pr, pb = bounds(panel)
        self.assertTrue(64 <= px < pr <= 1856 and 670 <= py < pb <= 1026)
        names = ("osdTitle", "osdProgram", "vodBarBoxBg", "vodSeekBackHint",
                 "vodPlayPauseHint", "vodSeekForwardHint", "vodOptionsHint", "backHint", "avInfo")
        for name in names:
            x, y, right, bottom = bounds(self.node(name))
            with self.subTest(name=name):
                self.assertTrue(px <= x < right <= pr and py <= y < bottom <= pb)
        self.assertLessEqual(bounds(self.node("avInfo"))[2], bounds(self.node("backHint"))[0])
        timeline_bottom = bounds(self.node("vodBarBoxBg"))[-1]
        self.assertTrue(all(bounds(self.node(name))[1] >= timeline_bottom
                            for name in ("vodSeekBackHint", "vodPlayPauseHint", "vodSeekForwardHint")))
        self.assertGreaterEqual(bounds(self.node("vodOptionsHint"))[1],
                                bounds(self.node("vodPlayPauseHint"))[-1])

    def test_explicit_hardware_hint_and_owned_episode_projection(self):
        for name, text in (("vodSeekBackHint", "Retroceder"),
                           ("vodPlayPauseHint", "Reproducir/Pausa"),
                           ("vodSeekForwardHint", "Adelantar"),
                           ("vodOptionsHint", "Opciones")):
            self.assertEqual(text, self.node(name).get("text"))
        for name, asset in (("vodSeekBackIcon", "seek_back.png"),
                            ("vodSeekForwardIcon", "seek_forward.png"),
                            ("vodOptionsIcon", "menu.png")):
            self.assertEqual("pkg:/images/ui/" + asset, self.node(name).get("uri"))
        # El XML no debe inventar un intervalo antes de cargar la preferencia.
        # La proyección real de 30/60 s se verifica en el arnés BrightScript.
        entry = (PLAYER / "VideoPlayer.brs").read_text()
        self.assertIn('interval = SeekIntervalPreference().ToStr() + " s"', entry)
        self.assertIn('m.vodSeekBackHint.text = "Retroceder " + interval', entry)
        self.assertIn('m.vodSeekForwardHint.text = "Adelantar " + interval', entry)
        for name in ("vodPreviousEpisode", "vodNextEpisode"):
            self.assertEqual(self.node(name).get("visible"), "false")
        self.assertIn("RefreshVodControlSurface()", entry)

    def test_two_rows_have_distinct_safe_focus_boxes(self):
        rows = [
            ("vodPreviousEpisode", "vodSeekBackHint", "vodPlayPauseHint",
             "vodSeekForwardHint", "vodNextEpisode"),
            ("vodAudioHint", "vodSubtitleHint", "vodQualityHint", "vodOptionsHint"),
        ]
        px, py, pr, pb = bounds(self.node("vodControlsPanel"))
        for row in rows:
            boxes = [bounds(self.node(name)) for name in row]
            for x, y, right, bottom in boxes:
                self.assertTrue(px <= x < right <= pr and py <= y < bottom <= pb)
            for left, right in zip(boxes, boxes[1:]):
                self.assertLess(left[2] + 8, right[0])
        self.assertLess(max(bounds(self.node(n))[3] for n in rows[0]),
                        min(bounds(self.node(n))[1] for n in rows[1]))

    def test_knob_geometry_agrees_with_reset_and_projection(self):
        track = self.node("progressBg")
        halo, knob = self.node("progressKnobHalo"), self.node("progressKnob")
        x, y, _, _ = bounds(track)
        self.assertEqual(ast.literal_eval(halo.get("translation")), [x - 12, y - 8])
        self.assertEqual(ast.literal_eval(knob.get("translation")), [x - 8, y - 4])
        self.assertEqual(y, 823)
        projection = (PLAYER / "vod/VodProgressPresentation.brs").read_text()
        entry = (PLAYER / "VideoPlayer.brs").read_text()
        self.assertIn(f"m.progressKnobHalo.translation = [{x} + fillW - 12, {y - 8}]", projection)
        self.assertIn(f"m.progressKnob.translation = [{x} + fillW - 8, {y - 4}]", projection)
        self.assertIn(f"m.progressKnobHalo.translation = [{x - 12}, {y - 8}]", entry)
        self.assertIn(f"m.progressKnob.translation = [{x - 8}, {y - 4}]", entry)

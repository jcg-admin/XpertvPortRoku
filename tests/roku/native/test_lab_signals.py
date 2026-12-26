"""Prueba que el colector no retiene parámetros privados ni adjudica Home."""
import unittest

from telemetry import parse_line


class LabSignalTests(unittest.TestCase):
    def test_launch_category_only(self):
        line = ('XPR_LAB_LIFECYCLE {"launch_source":"external_control",'
                '"previous_exit":"user_navigation","contentId":"private-test"}')
        self.assertEqual(parse_line(line), {
            "kind": "lab_lifecycle", "launch_source": "external_control",
            "previous_exit": "user_navigation",
        })

    def test_malformed_categories_are_not_observations(self):
        for bad in ('null', '{"launch_source":"home"}',
                    '{"launch_source":["home"],"previous_exit":"absent"}',
                    '{"launch_source":"home","previous_exit":"future-test"}'):
            with self.subTest(payload=bad):
                self.assertIsNone(parse_line("XPR_LAB_LIFECYCLE " + bad))

    def test_no_reason_is_explicitly_not_a_clean_exit(self):
        self.assertEqual(parse_line('XPR_LAB_LIFECYCLE {"launch_source":"absent",'
                                    '"previous_exit":"os_unknown"}')["previous_exit"], "os_unknown")

    def test_render_markers_keep_unknown_distinct_from_false(self):
        receipt = '"attempt":1,"elapsed_ms":1000,"state":"playing"'
        row = parse_line('XPR_NATIVE_LIVE {"kind":"sample",' + receipt
                         + ',"audio_render_advanced":false,"video_render_advanced":1,'
                           '"clip_id":7,"epoch":1,"audio":1700000000.25}')
        self.assertEqual(row, {"kind": "live_probe", "event": "sample", "attempt": 1,
                               "elapsed_ms": 1000, "state": "playing",
                               "audio_render_advanced": False})
        row = parse_line('XPR_NATIVE_LIVE {"kind":"state",' + receipt
                         + ',"audio_render_advanced":true}')
        self.assertNotIn("audio_render_advanced", row)

"""Pruebas de cronología local sin acceso a Roku, vídeos ni red."""
import unittest

from telemetry import Console, parse_line
from timeline import playback_windows


def point(ms, state, position=None, error=None):
    return {"media_elapsed_ms": ms, "player": {"state": state, "position_ms": position,
                                             "error_code": error}}


class TimelineTests(unittest.TestCase):
    def test_startup_buffer_and_rebuffer_are_different(self):
        windows = playback_windows([
            point(0, "buffering"), point(1000, "playing", 0),
            point(2000, "playing", 1000), point(3000, "buffering"),
            point(4000, "error", error=-3),
        ])
        self.assertEqual([entry["state"] for entry in windows],
                         ["buffering", "playing", "buffering", "error"])
        self.assertEqual(windows[0]["context"], "no_prior_playing_observed")
        self.assertEqual(windows[2]["context"], "after_playing_observed")
        self.assertEqual(windows[1]["advances"], 1)
        self.assertEqual(windows[3]["last_error_code"], -3)

    def test_permission_loss_and_version_change_never_bridge_windows(self):
        windows = playback_windows([
            point(1000, "playing", 22), {"foreground": "other"},
            point(2000, "playing", 22), {"player_issue": "ecp_http_403"},
            point(3000, "buffering"), point(8000, "buffering"),
        ])
        self.assertEqual(len(windows), 4)
        self.assertEqual(windows[2]["context"], "no_prior_playing_observed")

    def test_invalid_clock_or_stale_payload_breaks_observation(self):
        bad_rows = (
            {"player": {"state": "playing"}},
            point(True, "playing", 9),
            point(-1, "playing", 9),
            dict(point(1000, "playing", 9), foreground="other"),
            dict(point(1000, "playing", 9), player_issue="ecp_http_403"),
        )
        for bad in bad_rows:
            with self.subTest(bad=bad):
                windows = playback_windows([point(0, "playing", 9), bad,
                                            point(2000, "buffering")])
                self.assertEqual(windows[0]["samples"], 1)
                self.assertEqual(windows[-1]["context"], "no_prior_playing_observed")

    def test_equal_position_is_an_observation_not_a_result(self):
        same = playback_windows([point(i, "playing", 9) for i in (0, 1000, 2000, 3000)])
        self.assertTrue(same[0]["same_position_observed"])
        missing = playback_windows([point(i, "playing", p) for i, p in
                                    ((0, 9), (1000, None), (2000, 9), (3000, 9))])
        self.assertFalse(missing[0]["same_position_observed"])
        reset = playback_windows([point(0, "playing", 7), point(1000, "playing", 3)])
        self.assertEqual(reset[0]["position_resets"], 1)

    def test_vod_play_orders_separate_stationary_playback_samples(self):
        intent = parse_line("[XuperPlay] isLive=false fmt=mp4 codec=H.264/AVC")
        windows = playback_windows(
            [point(i, "playing", 9) for i in (0, 1000, 2000, 3000)],
            [dict(intent, elapsed_ms=1500)],
        )
        self.assertEqual([window["samples"] for window in windows], [2, 2])
        self.assertFalse(any(window["same_position_observed"] for window in windows))

    def test_vod_play_order_resets_buffering_context_but_hint_does_not(self):
        samples = [point(0, "playing", 22), point(1000, "buffering")]
        for line, expected in (
            ("[XuperPlay] isLive=false fmt=hls", "no_prior_playing_observed"),
            ("[XuperVOD] variant code=1 codec=H.264/AVC fmt=hls",
             "after_playing_observed"),
        ):
            with self.subTest(line=line):
                event = parse_line(line)
                self.assertIsNotNone(event)
                windows = playback_windows(samples, [dict(event, elapsed_ms=500)])
                self.assertEqual(windows[-1]["context"], expected)

    def test_sources_with_unclassified_format_still_split_attempts(self):
        for line in ("[XuperPlay] isLive=false fmt=unknown",
                     "[XuperPlay] isLive=false fmt=smooth",
                     "[XuperPlay] isLive=true fmt=hls"):
            with self.subTest(line=line):
                event = parse_line(line)
                self.assertIsNotNone(event)
                samples = [point(0, "playing", 18), point(1000, "buffering")]
                windows = playback_windows(samples, [dict(event, elapsed_ms=500)])
                self.assertEqual(windows[-1]["context"], "no_prior_playing_observed")

    def test_ambiguous_play_lines_cannot_mark_a_vod_boundary(self):
        for line in ("[XuperPlay] isLive=unknown fmt=hls",
                     "[XuperPlay] detail=https://private.invalid/?fmt=hls",
                     "[XuperPlay] isLive=false fmt=hls-extra"):
            with self.subTest(line=line):
                self.assertIsNone(parse_line(line))

    def test_console_aligns_sanitized_event_not_exception_body(self):
        console = Console("192.168.1.2")
        console.events.append((19.0, {"kind": "old"}))
        sanitized = parse_line("Runtime Error: debug text https://private.invalid/value")
        console.events.append((20.25, sanitized))
        self.assertEqual(console.timed_since(20),
                         [{"kind": "runtime_error", "elapsed_ms": 250}])
        self.assertEqual(console.since(20), [{"kind": "runtime_error"}])


if __name__ == "__main__":
    unittest.main()

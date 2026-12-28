"""Una marca de intento impide sumar posiciones de distintos orígenes."""
from unittest import TestCase
from unittest.mock import Mock

from monitor import follow
from telemetry import Console, parse_line


class MonitorAttemptTests(TestCase):
    def test_source_change_between_playing_samples(self):
        now = [0]
        def sleep(delay):
            now[0] += delay

        ecp = Mock()
        ecp.active.return_value = {"development_slot": True, "version": "2.0.154"}
        ecp.media.side_effect = [{"state": "playing", "position_ms": value}
                                 for value in (1000, 5000)]
        console = Mock()
        console.snapshot_since.return_value = ([], [
            {"kind": "live_probe", "event": "source_start", "elapsed_ms": 500,
             "attempt_elapsed_ms": 0, "attempt": 15}
        ])
        report = follow(ecp, console, "2.0.154", 2, clock=lambda: now[0],
                        sleep=sleep, output=lambda *args, **kwargs: None)
        self.assertEqual([row["advances"] for row in report["playback_windows"]], [0, 0])
        self.assertEqual(len(report["samples"]), 2)


    def test_late_media_never_outlives_its_console_snapshot(self):
        now = [0.0]
        console = Console("unused")
        ecp = Mock()
        ecp.active.return_value = {"development_slot": True, "version": "2.0.154"}

        def media():
            if now[0] > 0:
                console.events.append((2.1, parse_line("[XuperPlay] isLive=false fmt=mp4")))
                now[0] = 2.2
                return {"state": "playing", "position_ms": 5000}
            return {"state": "playing", "position_ms": 1000}

        ecp.media.side_effect = media
        report = follow(ecp, console, "2.0.154", 2, clock=lambda: now[0],
                        sleep=lambda delay: now.__setitem__(0, now[0] + delay),
                        output=lambda *args, **kwargs: None)
        self.assertEqual(report["console_timeline"], [])
        self.assertEqual([sample["media_elapsed_ms"] for sample in report["samples"]], [0])
        self.assertEqual([row["advances"] for row in report["playback_windows"]], [0])

    def test_late_foreground_result_does_not_start_media_query(self):
        now = [0.0]
        ecp = Mock()

        def active():
            now[0] = 2.1
            return {"development_slot": True, "version": "2.0.154"}

        ecp.active.side_effect = active
        ecp.media.return_value = {"state": "playing", "position_ms": 0}
        report = follow(ecp, Console("unused"), "2.0.154", 2,
                        clock=lambda: now[0], output=lambda *args, **kwargs: None)
        ecp.media.assert_not_called()
        self.assertEqual(report["samples"], [])


    def test_vod_boundary_uses_receipt_order_within_a_millisecond(self):
        for intent_time, expected in (
            (0.00005, [(2, 1)]),
            (0.0006, [(1, 0), (1, 0)]),
        ):
            with self.subTest(intent_time=intent_time):
                now = [0.0]
                console = Console("unused")
                console.events.append((intent_time, parse_line("[XuperPlay] isLive=false fmt=mp4")))
                console.events.append((0.5, parse_line("XPR_NATIVE_VOD_HANDOFF")))
                ecp = Mock()
                ecp.active.return_value = {"development_slot": True, "version": "2.0.154"}
                positions = iter((1000, 5000))

                def media():
                    now[0] += 0.0001
                    return {"state": "playing", "position_ms": next(positions)}

                ecp.media.side_effect = media
                report = follow(ecp, console, "2.0.154", 2, clock=lambda: now[0],
                                sleep=lambda delay: now.__setitem__(0, now[0] + delay),
                                output=lambda *args, **kwargs: None)
                self.assertEqual(report["samples"][0]["media_elapsed_ms"], 0)
                self.assertEqual(report["console_timeline"], [
                    {"kind": "play_intent", "format": "mp4", "elapsed_ms": 0},
                    {"kind": "vod_handoff", "elapsed_ms": 500},
                ])
                self.assertEqual([(row["samples"], row["advances"])
                                  for row in report["playback_windows"]], expected)

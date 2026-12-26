"""Una marca de intento impide sumar posiciones de distintos orígenes."""
from unittest import TestCase
from unittest.mock import Mock

from monitor import follow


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

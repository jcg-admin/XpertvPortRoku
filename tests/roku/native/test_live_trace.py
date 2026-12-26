"""Casos sintéticos del revisor de evidencia LAB, sin dispositivo."""
from copy import deepcopy
from pathlib import Path
import json
import unittest

from provenance import NativeError
from telemetry import Console
from verify_live_trace import summarize


def event(kind, at, attempt=1, **kwargs):
    return dict(kwargs, kind="live_probe", event=kind, attempt=attempt, elapsed_ms=at)


def report(rows):
    record = json.loads(Path(__file__).with_name("packages.json").read_bytes())["2.0.154"]
    return {
        "schema": "xpr_roku_native_v1", "mode": "monitor",
        "physical_acceptance": "not_adjudicated",
        "artifact": dict({k: record[k] for k in ("name", "sha256", "revision", "receipt_revision")},
                         version="2.0.154", entries=69),
        "services": {"console_connected": True, "console_disconnected": False},
        "monitor": {"console": rows, "interrupted": False},
    }


class LiveTraceTests(unittest.TestCase):
    def test_complete_observer_not_physical_acceptance(self):
        result = summarize(report([event("source_start", 0), event("sample", 1000, state="playing"),
                                   event("hidden", 1500)]))
        self.assertEqual(result["trace"], "bounded_trace_observed")
        self.assertEqual(result["physical_acceptance"], "not_adjudicated")
        self.assertEqual(result["installed_identity"], "not_established")

    def test_buffer_and_download_do_not_establish_position_advance(self):
        rows = [event("source_start", 0),
                event("buffer", 100, state="buffering", buffer_pct=100, position_s=1),
                event("download", 200, download_status=0, state="playing", position_s=20),
                event("sample", 1000, state="playing", position_s=20),
                event("sample", 2000, state="playing", position_s=20),
                event("hidden", 3000)]
        evidence = summarize(report(rows))["attempts"][0]["playback_observations"]
        self.assertEqual(evidence, {"playing_state_observed": True, "peak_buffer_pct": 100,
                                   "download_status_zero_count": 1, "playing_position_advances": 0})

    def test_increment_cannot_cross_attempt_or_nonplaying_gap(self):
        rows = [event("source_start", 0),
                event("sample", 1000, state="playing", position_s=20),
                event("sample", 2000, state="playing", position_s=21),
                event("sample", 3000, state="paused", position_s=21),
                event("sample", 4000, state="playing", position_s=25),
                event("sample", 8001, state="playing", position_s=30),
                event("sample", 8001, state="playing", position_s=31),
                event("state_mismatch", 8500),
                event("sample", 9000, state="playing", position_s=33),
                event("hidden", 9500),
                event("source_start", 0, attempt=2),
                event("sample", 1000, attempt=2, state="playing", position_s=70),
                event("hidden", 1500, attempt=2)]
        first, second = summarize(report(rows))["attempts"]
        self.assertEqual(first["playback_observations"]["playing_position_advances"], 1)
        self.assertEqual(second["playback_observations"]["playing_position_advances"], 0)

    def test_missing_start_or_terminal_stays_review(self):
        for rows in ([event("sample", 1000)], [event("source_start", 5)],
                     [event("sample", 2000), event("hidden", 3000)]):
            with self.subTest(rows=rows):
                self.assertEqual(summarize(report(rows))["trace"], "review_incomplete_trace")

    def test_timeout_or_count_cap(self):
        for rows in (
            [event("source_start", 0), event("limit", 90000)],
            [event("source_start", 0)] + [event("sample", i) for i in range(1, 179)]
            + [event("limit", 180)],
        ):
            self.assertEqual(summarize(report(rows))["trace"], "bounded_trace_observed")
        for rows in (
            [event("source_start", 0), event("limit", 1000)],
            [event("source_start", 0), event("hidden", 90000)],
        ):
            with self.assertRaisesRegex(NativeError, "live_trace_attempt_budget_invalid"):
                summarize(report(rows))

    def test_forged_artifact_and_out_of_order_trace(self):
        data = report([event("source_start", 0), event("hidden", 1500)])
        forged = deepcopy(data)
        forged["artifact"]["sha256"] = "0" * 64
        with self.assertRaisesRegex(NativeError, "live_trace_identity_mismatch"):
            summarize(forged)
        data["monitor"]["console"].append(event("sample", 1600))
        with self.assertRaisesRegex(NativeError, "live_trace_event_order_invalid"):
            summarize(data)

    def test_lost_or_truncated_console_never_complete(self):
        for interrupted, disconnected, padding in ((True, False, 0), (False, True, 0),
                                                     (False, False, 1022)):
            data = report([event("source_start", 0), event("hidden", 1500)]
                          + [{"kind": "runtime_error"}] * padding)
            data["monitor"]["interrupted"] = interrupted
            data["services"]["console_disconnected"] = disconnected
            self.assertEqual(summarize(data)["trace"], "review_incomplete_trace")

    def test_atomic_snapshot_keeps_clocks_and_capture_cutoff(self):
        console = Console("unused")
        console.events.extend([
            (9.0, event("sample", 1)),
            (10.5, event("sample", 880, attempt=14)),
            (11.0, event("source_start", 0, attempt=15)),
            (11.25, event("sample", 200, attempt=15)),
            (12.0, event("sample", 1000, attempt=15)),
        ])
        raw, timeline = console.snapshot_since(10, 11.5)
        self.assertEqual([r["elapsed_ms"] for r in raw], [880, 0, 200])
        self.assertEqual([r["elapsed_ms"] for r in timeline], [500, 1000, 1250])
        self.assertEqual([r["attempt_elapsed_ms"] for r in timeline], [880, 0, 200])
        self.assertEqual([r["attempt"] for r in timeline], [14, 15, 15])
        raw[0]["elapsed_ms"] = 42
        self.assertEqual(console.since(10)[0]["elapsed_ms"], 880)

    def test_timeline_preserves_both_clocks(self):
        console = Console("unused")
        console.events.append((12.5, event("sample", 20, attempt=2)))
        self.assertEqual(console.since(10)[0]["elapsed_ms"], 20)
        row, = console.timed_since(10)
        self.assertEqual(row["elapsed_ms"], 2500)
        self.assertEqual(row["attempt_elapsed_ms"], 20)


if __name__ == "__main__":
    unittest.main()

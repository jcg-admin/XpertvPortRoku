"""Reproduce el reporte del monitor mediante un transporte simulado."""
import contextlib
import io
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import Mock, patch

from campaign import emit
from lifecycle import main, summarize_report
from monitor import follow


class Clock:
    def __init__(self):
        self.now = 0

    def __call__(self):
        return self.now

    def sleep(self, interval):
        self.now += interval


def report_from_monitor(version, ecp):
    clock = Clock()
    console = Mock()
    console.snapshot_since.return_value = ([], [])
    result = follow(ecp, console, version, 3, clock=clock, sleep=clock.sleep, output=lambda *a, **k: None)
    return {"schema": "xpr_roku_native_v1", "mode": "monitor", "artifact": {"version": version},
            "task": "C06-01", "cases": [], "monitor": result}


class ReportTests(unittest.TestCase):
    def test_product_monitor_report_cli_with_no_slot_queries(self):
        device = Mock()
        device.active.side_effect = [{"development_slot": True, "version": "2.0.55"},
                                     {"development_slot": False, "version": None},
                                     {"development_slot": True, "version": "2.0.55"}]
        device.media.return_value = {"state": "stopped"}
        report = report_from_monitor("2.0.55", device)
        device.has_development_slot.assert_not_called()
        with tempfile.TemporaryDirectory() as tmp:
            output = Path(tmp) / "report"
            emit(output, report)
            argv = ["runner", str(output / "results.json"), "--home-ms", "900", "--relaunch-ms",
                    "1800", "--tile", "not_visible", "--route", "ecp"]
            text = io.StringIO()
            with patch("sys.argv", argv), contextlib.redirect_stdout(text):
                main()
            result = json.loads(text.getvalue())
        self.assertEqual(result["installed_slot_evidence_reason"], "slot_not_observed_during_home")
        self.assertEqual(result["relaunch_foreground_evidence"], "expected_foreground_after_action")

    def test_lab_console_only_is_not_product_evidence(self):
        lab = summarize_report(report_from_monitor("2.0.154", None), home_ms=900, tile="not_visible")
        self.assertEqual(lab["product_lifecycle_applicability"], "not_applicable_to_product")
        self.assertEqual(lab["installed_slot_evidence_reason"], "slot_not_queried_console_only")
        self.assertEqual(lab["foreground_after_home"], "unknown")
        self.assertEqual(lab["home_tile_operator_observation"], "not_visible")

    def test_contradictory_slot_and_foreground_data(self):
        report = report_from_monitor("2.0.55", None)
        report["monitor"] = {"console_only": False, "samples": [
            {"elapsed_ms": 0, "foreground": "expected", "expected_app_foreground": True},
            {"elapsed_ms": 1000, "foreground": "other", "dev_slot": "listed"},
            {"elapsed_ms": 1500, "foreground": "other", "dev_slot": "not_listed",
             "expected_app_foreground": True},
            {"elapsed_ms": 2000, "foreground": "expected", "expected_app_foreground": True},
        ]}
        result = summarize_report(report, home_ms=900, relaunch_ms=1900, route="ecp")
        self.assertEqual(result["installed_slot_evidence_reason"], "slot_observations_conflict")
        self.assertEqual(result["foreground_after_home"], "unknown")
        self.assertEqual(result["relaunch_foreground_evidence"], "unknown")

    def test_explicit_missing_tile_block_is_not_ecp_failure(self):
        report = report_from_monitor("2.0.55", None)
        blocked = summarize_report(report, home_ms=900, route="home_tile_blocked", tile="not_visible")
        skipped = summarize_report(report, home_ms=900, route="not_attempted", tile="not_visible")
        self.assertEqual(blocked["home_menu_relaunch_operator_result"], "blocked_by_missing_tile")
        self.assertEqual(skipped["home_menu_relaunch_operator_result"], "unknown")
        self.assertEqual(blocked["relaunch_foreground_evidence"], "unknown")
        with self.assertRaisesRegex(ValueError, "invalid_lifecycle_direct_observation"):
            summarize_report(report, home_ms=900, route="home_tile_blocked", tile="visible")

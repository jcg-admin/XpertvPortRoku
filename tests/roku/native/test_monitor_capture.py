"""Prueba la salida JSON/JUnit del monitor sin conexiones ni reloj real."""
import contextlib
from unittest.mock import call
import io
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from telemetry import Console
import xml.etree.ElementTree as ET

import monitor
import run_native


class MonitorCaptureTests(unittest.TestCase):
    def invoke(self, *, connected, disconnected, rows, interrupted, mixed=False):
        with tempfile.TemporaryDirectory() as temp:
            out = Path(temp) / "evidence"
            argv = ["runner", "monitor", "--archive", "simulated.zip",
                    "--version", "2.0.154", "--out", str(out)]
            if not mixed:
                argv.append("--console-only")
            model = {"console": rows, "interrupted": interrupted,
                     "status": "observed_not_adjudicated", "samples": []}
            stderr = io.StringIO()
            with (patch("sys.argv", argv),
                  patch.object(run_native, "identify", return_value=({}, b"")),
                  patch.object(run_native, "local_target", return_value="unused"),
                  patch.object(run_native, "local_port", return_value=True) as ports,
                  patch.object(run_native, "Ecp") as ecp,
                  patch.object(run_native, "Console") as console,
                  patch.object(monitor, "follow", return_value=model),
                  contextlib.redirect_stderr(stderr)):
                client = console.return_value.__enter__.return_value
                client.connected.is_set.return_value = connected
                client.lost = disconnected
                client.connect_issue = None if connected else "connect_refused"
                code = run_native.main()
                if mixed:
                    self.assertEqual(ports.call_args_list, [call("unused", 8060), call("unused", 80)])
                else:
                    ports.assert_not_called()
                    ecp.assert_not_called()
            return (code, json.loads((out / "results.json").read_bytes()),
                    ET.parse(out / "junit.xml").getroot(), stderr.getvalue())

    def test_no_connection_is_setup_error_with_skipped_junit(self):
        code, data, suite, stderr = self.invoke(
            connected=False, disconnected=False, rows=[], interrupted=False)
        self.assertEqual(code, 2)
        self.assertEqual(data["setup_reason"], "console_connection_not_established")
        self.assertEqual(data["monitor"]["capture_status"], "REVIEW")
        self.assertEqual(data["cases"], [])
        self.assertEqual((suite.get("tests"), suite.get("skipped"), suite.get("failures")),
                         ("1", "1", "0"))
        self.assertIn("console_connection_not_established", stderr)

    def test_silent_or_partial_capture_stays_review(self):
        for disconnected, interrupted, reason in (
            (False, False, "no_sanitized_console_events_captured"),
            (True, False, "console_connection_lost"),
            (False, True, "console_capture_interrupted"),
        ):
            with self.subTest(reason=reason):
                rows = [{"kind": "runtime_error"}] if disconnected or interrupted else []
                code, data, suite, _ = self.invoke(
                    connected=True, disconnected=disconnected, rows=rows, interrupted=interrupted)
                self.assertEqual(code, 3)
                self.assertIsNone(data["setup_reason"])
                self.assertEqual(data["monitor"]["console"], rows)
                self.assertEqual(data["monitor"]["capture_reason"], reason)
                self.assertIsNotNone(suite.find("testcase/skipped"))

    def test_successful_capture_has_no_functional_junit_case(self):
        code, data, suite, _ = self.invoke(
            connected=True, disconnected=False, rows=[{"kind": "runtime_error"}], interrupted=False)
        self.assertEqual(code, 0)
        self.assertEqual(data["monitor"]["capture_status"], "observed")
        self.assertEqual(data["physical_acceptance"], "not_adjudicated")
        self.assertEqual(suite.get("tests"), "0")

    def test_mixed_mode_does_not_preflight_console(self):
        code, data, _, _ = self.invoke(connected=False, disconnected=False,
                                       rows=[], interrupted=False, mixed=True)
        self.assertEqual(code, 2)
        self.assertIs(data["services"]["console_8085"], False)
        self.assertEqual(data["services"]["console_connect_issue"], "connect_refused")

    def test_connect_issue_never_contains_original_exception(self):
        for error, reason in ((TimeoutError("private"), "connect_timeout"),
                              (ConnectionRefusedError("private"), "connect_refused"),
                              (OSError("private"), "connect_unavailable")):
            with self.subTest(reason=reason), patch("telemetry.socket.create_connection", side_effect=error):
                console = Console("192.168.1.2")
                console._listen()
                self.assertFalse(console.connected.is_set())
                self.assertFalse(console.lost)
                self.assertEqual(console.connect_issue, reason)

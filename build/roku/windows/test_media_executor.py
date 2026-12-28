"""Controles portables del ejecutor; no sustituyen Windows."""

from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

import media_executor as executor


class MediaExecutorTest(unittest.TestCase):
    def test_stage_persists_bytes_and_exit(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)
            with patch.object(executor.subprocess, "run", return_value=
                              subprocess.CompletedProcess(["node"], 7, b"out\r\n", b"err")):
                record = executor.capture("compiler", ["node"], directory, directory, {}, 1)
            self.assertEqual(record["exit_code"], 7)
            self.assertEqual(record["status"], "FAIL")
            self.assertEqual((directory / "compiler.stdout").read_bytes(), b"out\r\n")
            self.assertEqual((directory / "compiler.stderr").read_bytes(), b"err")

    def test_timeout_is_not_a_child_exit(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)
            error = subprocess.TimeoutExpired(["node"], 1, output=b"partial", stderr=b"warn")
            with patch.object(executor.subprocess, "run", side_effect=error):
                record = executor.capture("fixture", ["node"], directory, directory, {}, 1)
            self.assertIsNone(record["exit_code"])
            self.assertEqual(record["status"], "TIMEOUT")
            self.assertEqual((directory / "fixture.stdout").read_bytes(), b"partial")

    def test_rejects_relative_tool_path(self):
        with self.assertRaisesRegex(ValueError, "absolute"):
            executor.local_input(Path("node.exe"))

    def test_host_gate_starts_nothing(self):
        with patch.object(executor.sys, "platform", "linux"):
            with patch.object(executor, "capture") as capture:
                with self.assertRaisesRegex(ValueError, "Windows x64"):
                    executor.execute(None, {}, None)
                capture.assert_not_called()

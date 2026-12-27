"""Comprueba la selección de host para las dos invocaciones del arnés."""

import importlib.util
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch


SCRIPT = Path(__file__).with_name("replay.py")
SPEC = importlib.util.spec_from_file_location("readiness_replay", SCRIPT)
REPLAY = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(REPLAY)


class ReplayHostTests(unittest.TestCase):
    def test_uses_platform_sdk_host_to_compile_and_run(self):
        for platform, host in (("linux", "dotnet"), ("win32", "dotnet.exe")):
            with self.subTest(platform=platform), TemporaryDirectory() as folder:
                root = Path(folder).resolve()
                sdk = root / "sdk with spaces"
                sdk.mkdir()
                (sdk / host).touch()
                output = root / "fixture output"
                args = [str(SCRIPT), str(sdk), str(output)]
                with patch.object(sys, "argv", args), patch.object(sys, "platform", platform):
                    with patch.object(REPLAY.subprocess, "run", return_value=type(
                            "Result", (), {"returncode": 0})()) as run:
                        self.assertEqual(REPLAY.main(), 0)
                self.assertEqual(run.call_count, 2)
                for call in run.call_args_list:
                    resolved_host = Path(call.args[0][0])
                    self.assertEqual(resolved_host, sdk / host)
                    self.assertTrue(resolved_host.is_file())

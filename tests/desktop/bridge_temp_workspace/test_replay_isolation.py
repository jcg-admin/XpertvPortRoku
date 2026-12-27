"""Comprueba que la limpieza de prueba permanece dentro del fixture."""

from pathlib import Path
import runpy
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch


SCRIPT = Path(__file__).with_name("replay.py")


class ReplayIsolationTests(unittest.TestCase):
    def test_selects_windows_host_and_overrides_windows_temp_paths(self):
        with TemporaryDirectory() as directory:
            root = Path(directory).resolve()
            sdk = root / "SDK with spaces"
            output = root / "fixture output"
            with patch.object(sys, "argv", [str(SCRIPT), str(sdk), str(output)]):
                with patch.object(sys, "platform", "win32"):
                    with patch.dict("os.environ", {"TEMP": "external", "TMP": "external"}):
                        with patch.object(subprocess, "run") as command:
                            runpy.run_path(str(SCRIPT), run_name="__main__")
            self.assertEqual(command.call_count, 2)
            for call in command.call_args_list:
                self.assertEqual(call.args[0][0], sdk / "dotnet.exe")
                for key in ("TEMP", "TMP", "TMPDIR"):
                    self.assertEqual(call.kwargs["env"][key],
                                     str(output / "system-temp"))
            self.assertEqual(command.call_args_list[-1].args[0][-1],
                             str(output / "system-temp"))

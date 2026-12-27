"""Verifica la procedencia de los archivos que recibe el compilador."""
from contextlib import redirect_stdout
import hashlib
import importlib.util
import io
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch


SCRIPT = Path(__file__).with_name("replay.py")
SPEC = importlib.util.spec_from_file_location("listener_replay", SCRIPT)
REPLAY = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(REPLAY)


class ListenerReceiptTests(unittest.TestCase):
    def test_net48_receipt_records_selected_fixture_and_declarations(self):
        for options, name in (([], "Replay.cs"), (["--loopback"], "Loopback.cs")):
            with self.subTest(name=name), TemporaryDirectory() as directory:
                sdk = Path(directory)
                refs = sdk / "references"
                refs.mkdir()
                for dll in ("mscorlib.dll", "System.dll", "System.Core.dll"):
                    (refs / dll).touch()
                output = sdk / "compiled"
                args = [str(SCRIPT), str(sdk), str(output), *options,
                        "--net48-references", str(refs)]
                stdout = io.StringIO()
                with patch.object(sys, "argv", args), redirect_stdout(stdout):
                    with patch.object(REPLAY.subprocess, "run") as command:
                        REPLAY.main()
                command.assert_called_once()
                for key, path in (
                    ("Declarations", output / "ListenerLifecycle.cs"),
                    ("Fixture", SCRIPT.with_name(name)),
                ):
                    self.assertIn(path, command.call_args.args[0])
                    digest = hashlib.sha256(path.read_bytes()).hexdigest()
                    self.assertEqual(stdout.getvalue().splitlines().count(
                        f"{key}_sha256={digest}"), 1)

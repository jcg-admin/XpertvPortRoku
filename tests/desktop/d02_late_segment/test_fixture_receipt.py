"""Comprueba que el recibo identifica las entradas del compilador."""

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
SPEC = importlib.util.spec_from_file_location("late_segment_replay", SCRIPT)
REPLAY = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(REPLAY)


class FixtureReceiptTests(unittest.TestCase):
    def test_net48_receipt_records_both_csharp_inputs(self):
        with TemporaryDirectory() as folder:
            root = Path(folder)
            references = root / "refs"
            references.mkdir()
            for name in ("mscorlib.dll", "System.dll", "System.Core.dll"):
                (references / name).touch()
            output = root / "out"
            args = [str(SCRIPT), str(root), str(output),
                    "--net48-references", str(references)]
            stdout = io.StringIO()
            with patch.object(sys, "argv", args), redirect_stdout(stdout):
                with patch.object(REPLAY.subprocess, "run") as command:
                    self.assertEqual(REPLAY.main(), 0)
            command.assert_called_once()
            for key, path in (
                ("Declarations_sha256", output / "Declarations.cs"),
                ("Fixture_sha256", SCRIPT.with_name("Replay.cs")),
            ):
                self.assertIn(str(path), command.call_args.args[0])
                self.assertIn(key + "=" + hashlib.sha256(path.read_bytes()).hexdigest(),
                              stdout.getvalue().splitlines())


    def test_generated_declarations_are_independent_of_bridge_checkout_eol(self):
        with TemporaryDirectory() as folder:
            root = Path(folder)
            source_dir = root / "bridge"
            source_dir.mkdir()
            references = root / "refs"
            references.mkdir()
            for name in ("mscorlib.dll", "System.dll", "System.Core.dll"):
                (references / name).touch()
            bridge = REPLAY.desktop_source_path(REPLAY.ROOT, "bridge")
            declarations = []
            hashes = []
            for eol, name in ((b"\n", "lf"), (b"\r\n", "crlf")):
                for source in bridge.parent.glob("*.cs"):
                    content = source.read_bytes().replace(b"\r\n", b"\n")
                    (source_dir / source.name).write_bytes(content.replace(b"\n", eol))
                output = root / name
                args = [str(SCRIPT), str(root), str(output),
                        "--net48-references", str(references)]
                stdout = io.StringIO()
                with patch.object(sys, "argv", args), redirect_stdout(stdout):
                    with patch.object(REPLAY, "desktop_source_path",
                                      return_value=source_dir / bridge.name):
                        with patch.object(REPLAY.subprocess, "run"):
                            self.assertEqual(REPLAY.main(), 0)
                declarations.append((output / "Declarations.cs").read_bytes())
                hashes.append(stdout.getvalue().splitlines())
            self.assertEqual(declarations[0], declarations[1])
            self.assertNotIn(b"\r", declarations[0])
            self.assertNotEqual(hashes[0][0], hashes[1][0])
            self.assertEqual(hashes[0][1:], hashes[1][1:])


if __name__ == "__main__":
    unittest.main()

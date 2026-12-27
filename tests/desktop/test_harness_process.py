"""Pruebas de captura sin Bridge, red ni requisitos de Windows."""
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

from harness_process import capture


class HarnessProcessTests(unittest.TestCase):
    def run_fixture(self, root, name, body, timeout=5):
        return capture([sys.executable, "-c", body], root, root, name, timeout)

    def test_preserves_real_exit_and_bytes(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            for name, code in (("zero", 0), ("nonzero", 7)):
                body = (
                    "import sys; sys.stdout.buffer.write(b'A\\xff\\x00'); "
                    f"sys.stderr.buffer.write(b'B\\xfe'); sys.exit({code})"
                )
                self.assertEqual(self.run_fixture(root, name, body), code)
                self.assertEqual((root / f"{name}.exit").read_bytes(), f"{code}\n".encode())
                self.assertEqual((root / f"{name}.stdout.log").read_bytes(), b"A\xff\x00")
                self.assertEqual((root / f"{name}.stderr.log").read_bytes(), b"B\xfe")

    def test_timeout_retains_output_and_is_not_success(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            body = (
                "import os,time; os.write(1,b'partial'); os.write(2,b'error'); time.sleep(15)"
            )
            self.assertEqual(self.run_fixture(root, "timeout", body, timeout=1), 124)
            self.assertEqual((root / "timeout.exit").read_bytes(), b"TIMEOUT\n")
            self.assertEqual((root / "timeout.stdout.log").read_bytes(), b"partial")
            self.assertEqual((root / "timeout.stderr.log").read_bytes(), b"error")

    def test_unknown_exit_is_not_success(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            with patch("harness_process.subprocess.run") as run:
                run.return_value.returncode = None
                self.assertEqual(capture(["unused"], root, root, "unknown", 1), 125)
            self.assertEqual((root / "unknown.exit").read_bytes(), b"EXIT_CODE_UNKNOWN\n")

    def test_existing_evidence_is_not_replaced(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            (root / "zero.exit").write_bytes(b"old\n")
            with self.assertRaises(FileExistsError):
                self.run_fixture(root, "zero", "raise SystemExit(0)")
            self.assertEqual((root / "zero.exit").read_bytes(), b"old\n")

    def test_cli_emits_matching_evidence(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            result = subprocess.run(
                [sys.executable, "-B", str(Path(__file__).with_name("harness_process.py")),
                 str(root), str(root), "cli", "5", sys.executable, "-c", "raise SystemExit(7)"],
                check=False, timeout=10,
            )
            self.assertEqual(result.returncode, 7)
            self.assertEqual((root / "cli.exit").read_bytes(), b"7\n")


if __name__ == "__main__":
    unittest.main()

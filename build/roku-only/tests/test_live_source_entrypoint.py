"""Comprueba el arranque de CLI sin abrir un ZIP histórico."""

from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

PROBE = Path(__file__).resolve().parents[3] / "tests" / "roku" / "run_live_source_probe.py"


class LiveSourceEntrypointTests(unittest.TestCase):
    """Distingue el arranque de la verificación de un artefacto."""

    def test_cli_help(self):
        result = subprocess.run(
            [sys.executable, "-B", str(PROBE), "--help"],
            capture_output=True, text=True, timeout=10,
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("--sha256", result.stdout)
        self.assertIn("archive", result.stdout)

    def test_digest_rejected_before_interpreter(self):
        with tempfile.TemporaryDirectory() as directory:
            candidate = Path(directory) / "invalid_candidate.bin"
            candidate.write_bytes(b"not a package")
            missing_interpreter = Path(directory) / "must_not_run"
            missing_interpreter.touch()
            result = subprocess.run(
                [sys.executable, "-B", str(PROBE), str(candidate),
                 str(missing_interpreter), "--sha256", "0" * 64],
                capture_output=True, text=True, timeout=10,
            )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("ValueError: Archive SHA-256 mismatch", result.stderr)
        self.assertEqual(result.stdout, "")


if __name__ == "__main__":
    unittest.main()

"""El arnés Bash usa LF sin normalizar fuentes ni bitácoras."""
from pathlib import Path
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[3]
RECIPES = ".agents/workspace/product-characterization/runs/w01-characterization-execution/receipts"


class ReplayCheckoutEolTests(unittest.TestCase):
    def test_exact_bash_entrypoints_checkout_as_lf(self):
        paths = [
            "tests/roku/replay_sessions.sh",
            RECIPES + "/replay.sh",
            RECIPES + "/coverage.sh",
        ]
        command = ["git", "-C", str(ROOT), "check-attr", "eol", "--", *paths]
        stdout = subprocess.check_output(command, text=True)
        self.assertEqual(stdout.splitlines(), [f"{p}: eol: lf" for p in paths])

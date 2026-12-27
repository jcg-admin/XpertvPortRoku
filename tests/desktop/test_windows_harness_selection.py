"""Verifica el alcance de reanudación sin ejecutar Windows en Linux."""
from pathlib import Path
import unittest


SCRIPT = Path(__file__).with_name("run_windows_verification.ps1")


class HarnessSelectionTests(unittest.TestCase):
    def test_only_selected_harnesses_reach_the_native_loop(self):
        source = SCRIPT.read_text(encoding="utf-8")
        self.assertIn("ValidateSet('Listener','Session')", source)
        self.assertIn("Harness selection requires NativeHarnesses scope", source)
        self.assertIn("Duplicate native harness selection", source)
        self.assertIn("foreach ($name in $selectedHarnesses)", source)
        self.assertLess(source.index("Harness selection requires NativeHarnesses scope"),
                        source.index("New-Item -ItemType Directory -Path $lab"))
        self.assertIn("harnesses = $selectedHarnesses", source)
        self.assertIn("listener = 'NOT_RUN'", source)
        self.assertIn("session = 'NOT_RUN'", source)

    def test_runbook_preserves_historical_revision_and_both_denominators(self):
        runbook = SCRIPT.parents[2] / "doc/quality/windows-verification.rst"
        text = runbook.read_text(encoding="utf-8")
        self.assertIn("d75669961f3fecc70651d15ce5680bfbdeebde7f", text)
        self.assertIn("-Scope NativeHarnesses -Harness Session", text)
        self.assertIn("listener = 9; session = 19", text)
        self.assertIn("31 controles de sesión", text)

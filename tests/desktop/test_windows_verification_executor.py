"""Controles de contrato y, si existe PowerShell, de invocación del ejecutor."""

import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import unittest


SCRIPT = Path(__file__).with_name("run_windows_verification.ps1")
POWERSHELL = shutil.which("powershell.exe") or shutil.which("pwsh")


class WindowsVerificationExecutorTests(unittest.TestCase):
    def test_scope_and_targets_are_closed(self):
        source = SCRIPT.read_text(encoding="utf-8")
        self.assertIn("ValidateSet('References','NativeHarnesses')", source)
        self.assertEqual(re.findall(r"'-t:([A-Za-z]+)'", source), ["Restore", "ResolveReferences"])
        self.assertIn("XprDesktopBuildAuthorized = 'false'", source)
        self.assertNotRegex(source, r"(?i)Invoke-WebRequest|Invoke-RestMethod|Start-BitsTransfer")

    def test_empty_scope_cannot_emit_setup_only_success(self):
        source = SCRIPT.read_text(encoding="utf-8")
        match = re.search(
            r"if \(\$Scope\.Count -eq 0\) \{ throw 'Select at least one verification scope' \}",
            source,
        )
        self.assertIsNotNone(match)
        self.assertLess(match.start(), source.index("New-Item -ItemType Directory -Path $lab"))

    def test_receipt_distinguishes_compile_launch_and_transcript_failures(self):
        source = SCRIPT.read_text(encoding="utf-8")
        compile_phase = source.index("$phase = 'harness_compile'")
        launch_phase = source.index("$phase = 'harness_execution'")
        transcript_phase = source.index("$phase = 'harness_transcript'")
        self.assertLess(compile_phase, source.index('Invoke-VerificationProcess $pythonExe $arguments'))
        self.assertLess(launch_phase, source.index('& $pythonExe -B $capture'))
        self.assertLess(transcript_phase, source.index('throw "Unexpected native case transcript: $name"'))
        self.assertLess(compile_phase, launch_phase)
        self.assertLess(launch_phase, transcript_phase)
        self.assertIn("$receipt.failure_phase = $phase", source)

    def test_active_session_count_matches_runbook(self):
        source = SCRIPT.read_text(encoding="utf-8")
        session = re.search(r"(?m)^\s*\$test = 'tests/desktop/d02_late_segment'\n"
                            r"\s*\$options = @\(\)\n\s*\$cases = (\d+)$", source)
        self.assertIsNotNone(session)
        runbook = SCRIPT.parents[2] / "doc/quality/windows-verification.rst"
        documented = re.search(r"y (\d+) controles de sesión", runbook.read_text(encoding="utf-8"))
        self.assertIsNotNone(documented)
        self.assertEqual((session[1], documented[1]), ("31", "31"))

    def test_runbook_does_not_recommend_the_incomplete_capture_path(self):
        runbook = SCRIPT.parents[2] / "doc/quality/windows-verification.rst"
        self.assertNotIn("$p.ExitCode", runbook.read_text(encoding="utf-8"))

    def test_archive_gates_precede_extraction(self):
        source = SCRIPT.read_text(encoding="utf-8")
        extract = source.index("::ExtractToDirectory(")
        for gate in ("Windows SDK archive SHA-512 mismatch", "net48 package SHA-256 mismatch",
                     "Copied archive hash mismatch"):
            self.assertLess(source.index(gate), extract)

    @unittest.skipUnless(POWERSHELL, "PowerShell no disponible")
    def test_rejects_production_scope(self):
        self._check_rejection("Production", "ValidateSet")

    @unittest.skipUnless(POWERSHELL and os.name != "nt", "Requiere PowerShell fuera de Windows")
    def test_rejects_non_windows(self):
        self._check_rejection("References", "Windows is required")

    def _check_rejection(self, scope, expected):
        with tempfile.TemporaryDirectory() as directory:
            target = Path(directory, "output")
            args = [
                POWERSHELL, "-NoProfile", "-NonInteractive", "-File", str(SCRIPT.resolve()),
                "-ExpectedRevision", "0" * 40, "-OutputDirectory", str(target),
                "-SdkArchive", "absent.zip", "-Net48Package", "absent.nupkg",
                "-Python", "absent.exe", "-OfflineConfirmed", "-Scope", scope,
            ]
            run = subprocess.run(args, text=True, capture_output=True, timeout=20, check=False)
            self.assertNotEqual(run.returncode, 0)
            self.assertIn(expected, run.stderr)
            self.assertFalse(target.exists())


if __name__ == "__main__":
    unittest.main()

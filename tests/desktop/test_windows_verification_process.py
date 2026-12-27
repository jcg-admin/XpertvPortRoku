"""Pruebas aisladas de la funcion PowerShell de captura, sin ejecutar la etapa."""
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

SCRIPT = Path(__file__).with_name("run_windows_verification.ps1")
SHELL = shutil.which("powershell.exe") or shutil.which("pwsh")

PROBE = r"""
param($Runner, $Python, $Probe, $Lab)
$ErrorActionPreference = 'Stop'
$tokens = $null; $errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($Runner, [ref]$tokens, [ref]$errors)
if ($errors) { throw ($errors | Out-String) }
$definition = $ast.Find({param($node)
    $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
    $node.Name -eq 'Invoke-VerificationProcess'
}, $false)
. ([scriptblock]::Create($definition.Extent.Text))
$repo = $Lab
foreach ($name in 'zero','nonzero','timeout') {
    $failed = $false
    try { Invoke-VerificationProcess $Python @($Probe, $name) $name 3 }
    catch { $failed = $true }
    if ($failed -ne ($name -ne 'zero')) { throw "Unexpected result: $name" }
}
"""


class VerificationProcessTests(unittest.TestCase):
    def test_completion_requires_known_numeric_exit_and_stream_drain(self):
        source = SCRIPT.read_text(encoding="utf-8")
        self.assertIn("$process.Handle", source)
        self.assertIn("$exitCode -isnot [int]", source)
        self.assertIn("'EXIT_CODE_UNKNOWN'", source)
        self.assertIn("'CAPTURE_INCOMPLETE'", source)
        self.assertEqual(source.count(".BaseStream.CopyToAsync("), 2)

    @unittest.skipUnless(SHELL, "PowerShell no disponible")
    def test_zero_nonzero_and_timeout_capture(self):
        with tempfile.TemporaryDirectory(prefix="xpr process ") as tmp:
            root = Path(tmp)
            ps = root / "probe.ps1"
            ps.write_text(PROBE, encoding="ascii")
            child = root / "child.py"
            child.write_text(
                "import sys, time\n"
                "print('stdout', flush=True)\n"
                "print('stderr', file=sys.stderr, flush=True)\n"
                "if sys.argv[1] == 'timeout': time.sleep(30)\n"
                "sys.exit(7 if sys.argv[1] == 'nonzero' else 0)\n",
                encoding="ascii",
            )
            result = subprocess.run(
                [SHELL, "-NoProfile", "-NonInteractive", "-File", str(ps),
                 str(SCRIPT.resolve()), sys.executable, str(child), tmp],
                capture_output=True, text=True, timeout=25, check=False,
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            for name, code in (("zero", "0"), ("nonzero", "7"), ("timeout", "TIMEOUT")):
                self.assertEqual((root / f"{name}.exit").read_text().strip(), code)
                self.assertEqual((root / f"{name}.stdout.log").read_text().strip(), "stdout")
                self.assertEqual((root / f"{name}.stderr.log").read_text().strip(), "stderr")


if __name__ == "__main__":
    unittest.main()

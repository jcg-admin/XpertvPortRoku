"""Controles del insumo Python antes de crear evidencia Windows."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

SCRIPT = Path(__file__).with_name("run_windows_verification.ps1")
SHELL = shutil.which("powershell.exe") or shutil.which("pwsh")

PROBE = r"""
param($Runner, $Lab)
$ErrorActionPreference = 'Stop'
$tokens = $null; $errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($Runner, [ref]$tokens, [ref]$errors)
if ($errors) { throw ($errors | Out-String) }
$validator = $ast.Find({param($node)
    $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
    $node.Name -eq 'Get-VerifiedPythonInput'
}, $false)
. ([scriptblock]::Create($validator.Extent.Text))
function Assert-Rejected($path, $message) {
    try { $null = Get-VerifiedPythonInput $path }
    catch { if ($_.Exception.Message -notlike "*$message*") { throw }; return }
    throw "Input was accepted: $path"
}
Assert-Rejected 'python.exe' 'absolute local .exe'
Assert-Rejected 'C:\Users\fixture\AppData\Local\Microsoft\WindowsApps\python.exe' 'WindowsApps alias'
Assert-Rejected (Join-Path $Lab 'absent.exe') 'missing or unreadable'
$fixture = Join-Path $Lab 'fixture.exe'
Set-Content -LiteralPath $fixture -Value 'synthetic' -Encoding Ascii
$result = Get-VerifiedPythonInput $fixture
if ($result.path -ne $fixture -or $result.sha256 -notmatch '^[a-f0-9]{64}$') { throw 'Invalid receipt' }
function Get-FileHash { return $null }
Assert-Rejected $fixture 'SHA-256 unavailable'
function Get-FileHash { throw 'fixture hash failure' }
Assert-Rejected $fixture 'SHA-256 unavailable'
"""


class WindowsPythonInputTests(unittest.TestCase):
    def test_validated_hash_precedes_output_creation(self):
        source = SCRIPT.read_text(encoding="utf-8")
        self.assertLess(source.index("$pythonInput = Get-VerifiedPythonInput $Python"),
                        source.index("New-Item -ItemType Directory -Path $lab"))
        self.assertIn("python_sha256 = $pythonInput.sha256", source)
        validator = source.split("function Get-VerifiedPythonInput", 1)[1].split("\n}\n", 1)[0]
        self.assertLess(validator.index("WindowsApps alias"), validator.index("Get-FileHash"))
        self.assertIn("SHA-256 unavailable", validator)

    @unittest.skipUnless(os.name == "nt" and SHELL, "Requiere PowerShell Windows")
    def test_python_input_gate(self):
        with tempfile.TemporaryDirectory() as directory:
            probe = Path(directory, "probe.ps1")
            probe.write_text(PROBE, encoding="ascii")
            run = subprocess.run(
                [SHELL, "-NoProfile", "-NonInteractive", "-File", str(probe),
                 str(SCRIPT.resolve()), directory],
                capture_output=True, text=True, timeout=25, check=False,
            )
            self.assertEqual(run.returncode, 0, run.stderr)


if __name__ == "__main__":
    unittest.main()

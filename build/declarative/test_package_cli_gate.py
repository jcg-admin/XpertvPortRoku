"""Valida el contrato CLI con la puerta existente sin construir un ZIP."""

from pathlib import Path
import runpy
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch


SCRIPT = Path(__file__).with_name("package_channel.py")


class PackageCliGateTests(unittest.TestCase):
    def test_cli_forwards_evidence_to_gate_before_any_packaging(self):
        with tempfile.TemporaryDirectory(prefix="xpr gate path ") as directory:
            root = Path(directory)
            output = root / "XuperTV-Roku-2.0.57.zip"
            evidence = root / "gate evidence.json"
            revision = "a" * 40
            digest = "b" * 64
            argv = [str(SCRIPT), str(root / "absent-stage"), str(output),
                    str(root / "absent-contract.json"), "--authorization-sha256", digest,
                    "--revision", revision, "--profile", "owned-roku",
                    "--gate-evidence", str(evidence)]
            with patch.object(sys, "argv", argv), patch.object(
                subprocess, "run", return_value=subprocess.CompletedProcess(
                    [], 2, stdout="Synthetic Gate denial", stderr="")
            ) as gate:
                with self.assertRaisesRegex(ValueError, "Synthetic Gate denial"):
                    runpy.run_path(str(SCRIPT), run_name="__main__")
            gate.assert_called_once_with(
                [sys.executable, "-B", "-E", "-s", str(SCRIPT.parents[1] / "roku/verify_qualification_gate.py"),
                 str(evidence), "--revision", revision, "--action", "packaging",
                 "--package-authorization-sha256", digest],
                capture_output=True, text=True, check=False,
            )
            self.assertFalse(output.exists())

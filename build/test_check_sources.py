"""Ejecuta el preflight POSIX desde una ruta de trabajo independiente."""

import os
from pathlib import Path
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest


@unittest.skipUnless(shutil.which("sh"), "POSIX shell not installed")
class CheckSourcesTest(unittest.TestCase):
    def test_reads_both_products_from_another_directory(self):
        script = Path(__file__).resolve().with_name("check_sources.sh")
        with TemporaryDirectory(prefix="xpr working directory ") as elsewhere:
            result = subprocess.run(
                ["sh", str(script)], cwd=elsewhere,
                env={**os.environ, "PYTHON": sys.executable},
                text=True, capture_output=True, check=False, timeout=30,
            )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("rutas existentes", result.stdout)
        self.assertIn('"built": false', result.stdout)
        self.assertIn('"package_generated": false', result.stdout)

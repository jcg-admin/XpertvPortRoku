"""Ejecuta el preflight activo desde fuera del repositorio."""

import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest


ROOT = Path(__file__).resolve().parents[3]


class CrossbuildLocationTest(unittest.TestCase):
    def test_one_preflight_at_product_build_path(self):
        with TemporaryDirectory() as folder:
            result = subprocess.run(
                [sys.executable, "-B", str(ROOT / "build/desktop/crossbuild.py")],
                cwd=folder, capture_output=True, text=True, timeout=10,
            )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertFalse((ROOT / ".agents/tools/crossbuild.py").exists())
        plan = json.loads(result.stdout)
        self.assertIs(plan["built"], False)
        self.assertIs(plan["package_generated"], False)
        for product, stem in (("bridge", "XuperTvBridge"), ("installer", "XuperTvInstaller")):
            prefix = f"xupertv-desktop/{product}/{stem}"
            self.assertEqual(plan[product]["path"], f"{prefix}.cs")
            self.assertEqual(plan[product]["project"]["path"], f"{prefix}.csproj")

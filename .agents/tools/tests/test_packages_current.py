"""Comprueba inventario, reproducibilidad y alcance operativo sin legados."""

from contextlib import redirect_stdout
from io import StringIO
import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import packages
import verify


class CurrentPackageTests(unittest.TestCase):
    def test_roundtrip_uses_only_fixture_source(self):
        with TemporaryDirectory() as directory:
            stage = Path(directory)
            for name in ("manifest", "components/a.xml", "images/a.png",
                         "rsc/a.dat", "source/a.brs", "installer/ignored.cs"):
                path = stage / name
                path.parent.mkdir(exist_ok=True)
                path.write_bytes(name.encode())
            report = packages.verify_current(stage)
            self.assertEqual(report["files"], 5)
            self.assertTrue(report["reproducible"])
            self.assertEqual(set(report["members"]), {
                "manifest", "components/a.xml", "images/a.png",
                "rsc/a.dat", "source/a.brs",
            })
            self.assertFalse(list(stage.glob("*.zip")))

    def test_gate_no_longer_dispatches_legacy_comparisons(self):
        with TemporaryDirectory() as directory, redirect_stdout(StringIO()), \
             patch.object(verify.shutil, "which", return_value="fixture"), \
             patch.object(verify.importlib.util, "find_spec", return_value=True), \
             patch.object(verify.subprocess, "run") as run:
            run.return_value.returncode = 0
            output = Path(directory) / "results"
            verify.verify(output)
            outcomes = json.loads((output / "outcomes.json").read_text())
            self.assertEqual(outcomes.get("package_integrity"), "passed")
            self.assertFalse({"compare", "auxiliary", "managed", "provenance",
                              "desktop_check", "assembly"} & outcomes.keys())
            self.assertTrue(any(call.args[0][1:] == [
                ".agents/tools/packages.py", "check"
            ] for call in run.call_args_list))


if __name__ == "__main__":
    unittest.main()

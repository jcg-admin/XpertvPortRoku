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

    def test_source_inventory_never_serializes_a_product_archive(self):
        with TemporaryDirectory() as directory:
            stage = Path(directory)
            for name in ("manifest", "components/a.xml", "images/a.png", "rsc/a.dat", "source/a.brs"):
                path = stage / name
                path.parent.mkdir(exist_ok=True)
                path.write_bytes(b"synthetic")
            with patch.object(packages, "build", side_effect=AssertionError("do not package")):
                plan = packages.source_inventory(stage)
            self.assertEqual(plan["files"], 5)
            self.assertFalse(plan["package_generated"])

    def test_owned_notice_survives_source_inventory(self):
        with TemporaryDirectory() as directory:
            stage = Path(directory)
            for name in ("manifest", "NOTICE.txt", "components/a.xml", "images/a.png",
                         "rsc/a.dat", "source/a.brs", "EXTRA.txt"):
                path = stage / name
                path.parent.mkdir(exist_ok=True)
                path.write_bytes(name.encode())
            with patch.object(packages, "build", side_effect=AssertionError("do not package")):
                plan = packages.source_inventory(stage)
            self.assertEqual(plan["members"].get("NOTICE.txt"), (10, packages.digest(b"NOTICE.txt")))
            self.assertNotIn("EXTRA.txt", plan["members"])

    def test_notice_must_be_a_regular_file(self):
        with TemporaryDirectory() as directory:
            stage = Path(directory)
            for name in ("manifest", "components/a.xml", "images/a.png", "rsc/a.dat", "source/a.brs"):
                path = stage / name
                path.parent.mkdir(exist_ok=True)
                path.write_bytes(name.encode())
            notice = stage / "NOTICE.txt"
            notice.mkdir()
            with self.assertRaisesRegex(ValueError, "NOTICE.txt"):
                packages.source_inventory(stage)
            notice.rmdir()
            notice.symlink_to(stage / "manifest")
            with self.assertRaisesRegex(ValueError, "NOTICE.txt"):
                packages.source_inventory(stage)

    def test_structure_uses_current_entrypoint_case(self):
        with TemporaryDirectory() as directory, redirect_stdout(StringIO()):
            app = Path(directory)
            for name in ("manifest", "source/Main.brs", "components/MainScene.xml"):
                path = app / name
                path.parent.mkdir(exist_ok=True)
                path.write_bytes(b"synthetic")
            with patch.object(verify, "APP", app):
                verify.inspect("structure")

    def test_gate_no_longer_dispatches_legacy_comparisons(self):
        with TemporaryDirectory() as directory, redirect_stdout(StringIO()), \
             patch.object(verify.shutil, "which", return_value="fixture"), \
             patch.object(verify.importlib.util, "find_spec", return_value=True), \
             patch.object(verify.subprocess, "run") as run:
            run.return_value.returncode = 0
            output = Path(directory) / "results"
            verify.verify(output)
            outcomes = json.loads((output / "outcomes.json").read_text())
            self.assertEqual(outcomes.get("source_inventory"), "passed")
            self.assertFalse({"compare", "auxiliary", "managed", "provenance",
                              "desktop_check", "assembly", "context", "isolation", "recovery"} & outcomes.keys())
            self.assertTrue(any(call.args[0][1:] == [
                ".agents/tools/packages.py", "plan"
            ] for call in run.call_args_list))


if __name__ == "__main__":
    unittest.main()

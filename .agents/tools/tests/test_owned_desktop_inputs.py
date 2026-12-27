"""Comprueba la preparación de Bridge sin construir ni ejecutar PE."""

import hashlib
import sys
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest


TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
sys.path.insert(0, str(TOOLS.parents[1] / "build/desktop"))
import crossbuild


class OwnedDesktopInputTest(unittest.TestCase):
    def setUp(self):
        workspace = TemporaryDirectory()
        self.addCleanup(workspace.cleanup)
        self.root = Path(workspace.name).resolve()
        self.bridge_source = self.write("xupertv-desktop/bridge/XuperTvBridge.cs", b"bridge source")
        self.installer_source = self.write("xupertv-desktop/installer/XuperTvInstaller.cs", b"installer source")
        self.bridge_project = self.write("xupertv-desktop/bridge/XuperTvBridge.csproj", (TOOLS.parents[1] / "xupertv-desktop/bridge/XuperTvBridge.csproj").read_bytes())
        self.installer_project = self.write(
            "xupertv-desktop/installer/XuperTvInstaller.csproj", (TOOLS.parents[1] / "xupertv-desktop/installer/XuperTvInstaller.csproj").read_bytes()
        )

    def write(self, relative, data):
        target = self.root / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
        return target

    def test_plan_reads_only_own_desktop_sources(self):
        result = crossbuild.source_plan(self.root)
        self.assertEqual(result["bridge"]["path"], self.bridge_source.relative_to(self.root).as_posix())
        self.assertNotIn("installer", result)
        self.assertNotIn("installer_resource", result)
        self.assertFalse(result["package_generated"])

    def test_plan_records_the_projects_that_control_the_build(self):
        result = crossbuild.source_plan(self.root)
        data = self.bridge_project.read_bytes()
        self.assertEqual(result["bridge"]["project"], {
            "path": self.bridge_project.relative_to(self.root).as_posix(),
            "bytes": len(data),
            "sha256": hashlib.sha256(data).hexdigest(),
        })

    def test_plan_does_not_need_a_historical_installer_checkout(self):
        self.installer_project.unlink()
        self.installer_source.unlink()
        self.assertIn("bridge", crossbuild.source_plan(self.root))

    def test_missing_project_stops_preflight(self):
        self.bridge_project.unlink()
        with self.assertRaisesRegex(ValueError, "project"):
            crossbuild.source_plan(self.root)

    def test_project_cannot_name_a_different_compile_source(self):
        raw = self.bridge_project.read_bytes().replace(
            b'Include="XuperTvBridge.cs"', b'Include="OtherBridge.cs"'
        )
        self.bridge_project.write_bytes(raw)
        with self.assertRaisesRegex(ValueError, "compile source"):
            crossbuild.source_plan(self.root)

    def test_project_cannot_hide_compile_source_in_inactive_group(self):
        original = self.bridge_project.read_bytes()
        self.assertEqual(original.count(b"<ItemGroup>"), 1)
        self.bridge_project.write_bytes(original.replace(
            b"<ItemGroup>", b'<ItemGroup Condition="false">'
        ))
        with self.assertRaisesRegex(ValueError, "compile source"):
            crossbuild.source_plan(self.root)

    def test_project_cannot_condition_the_default_compile_opt_out(self):
        original = self.bridge_project.read_bytes()
        for token in (b"PropertyGroup", b"EnableDefaultCompileItems"):
            with self.subTest(token=token):
                opening = b"<" + token + b">"
                self.assertIn(opening, original)
                self.bridge_project.write_bytes(original.replace(
                    opening, b"<" + token + b' Condition="false">', 1
                ))
                with self.assertRaisesRegex(ValueError, "compile source"):
                    crossbuild.source_plan(self.root)

    def test_ambiguous_source_stops_preflight(self):
        self.write("xupertv-roku/installer/XuperTvBridge.cs", b"duplicate")
        with self.assertRaisesRegex(ValueError, "Expected exactly one bridge source"):
            crossbuild.source_plan(self.root)

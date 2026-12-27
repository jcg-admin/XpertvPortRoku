"""Prueba preparación y control de salidas sin construir ni ejecutar PE."""

import hashlib
import sys
from pathlib import Path
from tempfile import TemporaryDirectory
from types import ModuleType, SimpleNamespace
import unittest
from unittest.mock import Mock, patch


TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
sys.path.insert(0, str(TOOLS.parents[1] / "build/desktop"))
with patch.dict(sys.modules, {"dnfile": ModuleType("dnfile")}):
    import crossbuild
    import desktop_check


class OwnedDesktopInputTest(unittest.TestCase):
    def setUp(self):
        workspace = TemporaryDirectory()
        self.addCleanup(workspace.cleanup)
        self.root = Path(workspace.name)
        self.bridge_source = self.write("xupertv-desktop/bridge/XuperTvBridge.cs", b"bridge source")
        self.installer_source = self.write("xupertv-desktop/installer/XuperTvInstaller.cs", b"installer source")
        self.bridge_project = self.write("xupertv-desktop/bridge/XuperTvBridge.csproj", (TOOLS.parents[1] / "xupertv-desktop/bridge/XuperTvBridge.csproj").read_bytes())
        self.installer_project = self.write(
            "xupertv-desktop/installer/XuperTvInstaller.csproj", (TOOLS.parents[1] / "xupertv-desktop/installer/XuperTvInstaller.csproj").read_bytes()
        )
        self.bridge = self.write("owned/Bridge.exe", b"synthetic bridge")
        self.installer = self.write("owned/Installer.exe", b"synthetic installer")
        self.channel = self.write("owned/Channel.zip", b"synthetic own channel")
        self.authorization = self.write("authorization.json", b"synthetic authority")
        self.authority = {"bytes": len(self.channel.read_bytes()), "sha256": "channel"}
        self.checker = SimpleNamespace(approved_resource=Mock(return_value=self.authority),
                                       validate_input=Mock(return_value=self.channel.read_bytes()),
                                       check_emitted=Mock(side_effect=[{"bridge": True},
                                                                        {"installer": True}]))

    def write(self, relative, data):
        target = self.root / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
        return target

    def verify(self, bridge=None):
        return desktop_check.verify_outputs(
            bridge or self.bridge, self.installer, self.channel, self.authorization,
            "a" * 64, "b" * 40, "optimized", backend=self.checker
        )

    def test_plan_reads_only_own_desktop_sources(self):
        result = crossbuild.source_plan(self.root)
        self.assertEqual(result["bridge"]["path"], self.bridge_source.relative_to(self.root).as_posix())
        self.assertEqual(result["installer"]["path"], self.installer_source.relative_to(self.root).as_posix())
        self.assertFalse(result["package_generated"])

    def test_plan_records_the_projects_that_control_the_build(self):
        result = crossbuild.source_plan(self.root)
        for component, project in (
            ("bridge", self.bridge_project),
            ("installer", self.installer_project),
        ):
            with self.subTest(component=component):
                data = project.read_bytes()
                self.assertEqual(result[component]["project"], {
                    "path": project.relative_to(self.root).as_posix(),
                    "bytes": len(data),
                    "sha256": hashlib.sha256(data).hexdigest(),
                })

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

    def test_read_only_inspection_uses_authorized_own_channel(self):
        result = self.verify()
        self.checker.approved_resource.assert_called_once_with(
            "b" * 40, "optimized", self.authorization, "a" * 64
        )
        self.checker.validate_input.assert_called_once_with(self.channel, self.authority)
        self.checker.check_emitted.assert_any_call("Bridge", self.bridge.read_bytes())
        self.checker.check_emitted.assert_any_call(
            "Installer", self.installer.read_bytes(), self.channel.read_bytes(), self.authority
        )
        self.assertFalse(result["executed"])

    def test_missing_own_artifact_stops_before_checkers(self):
        with self.assertRaises((OSError, ValueError)):
            self.verify(self.root / "missing.exe")
        self.checker.approved_resource.assert_not_called()
        self.checker.check_emitted.assert_not_called()

    def test_rejected_channel_stops_before_reading_desktop_output(self):
        self.checker.validate_input.side_effect = ValueError("not authorized")
        with self.assertRaisesRegex(ValueError, "not authorized"):
            self.verify()
        self.checker.check_emitted.assert_not_called()

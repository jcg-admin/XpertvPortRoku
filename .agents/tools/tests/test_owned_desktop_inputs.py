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
        self.audio_source = self.write("xupertv-desktop/bridge/BridgeAudioMapping.cs",
                                       b"fixture audio mapping")
        self.encoder_source = self.write("xupertv-desktop/bridge/BridgeEncoderArguments.cs",
                                         b"fixture encoder arguments")
        self.readiness_source = self.write("xupertv-desktop/bridge/BridgeHlsReadiness.cs",
                                           b"fixture HLS readiness")
        self.http_source = self.write("xupertv-desktop/bridge/BridgeHttpResponse.cs",
                                      b"fixture HTTP response")
        self.session_source = self.write("xupertv-desktop/bridge/BridgeSessionPolicy.cs",
                                         b"fixture session policy")
        self.retirement_source = self.write(
            "xupertv-desktop/bridge/BridgeSessionRetirement.cs", b"fixture session retirement")
        self.lifecycle_source = self.write(
            "xupertv-desktop/bridge/BridgeFfmpegLifecycle.cs", b"fixture FFmpeg lifecycle")
        self.file_reads_source = self.write(
            "xupertv-desktop/bridge/BridgeHlsFileReads.cs", b"fixture HLS file reads")
        self.ui_source = self.write(
            "xupertv-desktop/bridge/BridgeUiUpdates.cs", b"fixture UI updates")
        self.listener_source = self.write(
            "xupertv-desktop/bridge/BridgeTcpListenerLifecycle.cs", b"fixture listener lifecycle")
        self.workspace_source = self.write(
            "xupertv-desktop/bridge/BridgeTempWorkspace.cs", b"fixture temp workspace")
        self.discovery_source = self.write(
            "xupertv-desktop/bridge/BridgeFfmpegDiscovery.cs", b"fixture FFmpeg discovery")
        raw = (TOOLS.parents[1] / "xupertv-desktop/bridge/XuperTvBridge.csproj").read_bytes()
        if b'<Compile Include="BridgeAudioMapping.cs"' not in raw:
            raw = raw.replace(b'<Compile Include="XuperTvBridge.cs" />',
                              b'<Compile Include="XuperTvBridge.cs" />\n'
                              b'    <Compile Include="BridgeAudioMapping.cs" />')
        if b'<Compile Include="BridgeEncoderArguments.cs"' not in raw:
            raw = raw.replace(b'<Compile Include="BridgeAudioMapping.cs" />',
                              b'<Compile Include="BridgeAudioMapping.cs" />\n'
                              b'    <Compile Include="BridgeEncoderArguments.cs" />')
        if b'<Compile Include="BridgeHlsReadiness.cs"' not in raw:
            raw = raw.replace(b'<Compile Include="BridgeEncoderArguments.cs" />',
                              b'<Compile Include="BridgeEncoderArguments.cs" />\n'
                              b'    <Compile Include="BridgeHlsReadiness.cs" />')
        if b'<Compile Include="BridgeHttpResponse.cs"' not in raw:
            raw = raw.replace(b'<Compile Include="BridgeHlsReadiness.cs" />',
                              b'<Compile Include="BridgeHlsReadiness.cs" />\n'
                              b'    <Compile Include="BridgeHttpResponse.cs" />')
        if b'<Compile Include="BridgeSessionPolicy.cs"' not in raw:
            raw = raw.replace(b'<Compile Include="BridgeHttpResponse.cs" />',
                              b'<Compile Include="BridgeHttpResponse.cs" />\n'
                              b'    <Compile Include="BridgeSessionPolicy.cs" />')
        if b'<Compile Include="BridgeSessionRetirement.cs"' not in raw:
            raw = raw.replace(b'<Compile Include="BridgeSessionPolicy.cs" />',
                              b'<Compile Include="BridgeSessionPolicy.cs" />\n'
                              b'    <Compile Include="BridgeSessionRetirement.cs" />')
        if b'<Compile Include="BridgeFfmpegLifecycle.cs"' not in raw:
            raw = raw.replace(b'<Compile Include="BridgeSessionRetirement.cs" />',
                              b'<Compile Include="BridgeSessionRetirement.cs" />\n'
                              b'    <Compile Include="BridgeFfmpegLifecycle.cs" />')
        if b'<Compile Include="BridgeHlsFileReads.cs"' not in raw:
            raw = raw.replace(b'<Compile Include="BridgeFfmpegLifecycle.cs" />',
                              b'<Compile Include="BridgeFfmpegLifecycle.cs" />\n'
                              b'    <Compile Include="BridgeHlsFileReads.cs" />')
        if b'<Compile Include="BridgeUiUpdates.cs"' not in raw:
            raw = raw.replace(b'<Compile Include="BridgeHlsFileReads.cs" />',
                              b'<Compile Include="BridgeHlsFileReads.cs" />\n'
                              b'    <Compile Include="BridgeUiUpdates.cs" />')
        if b'<Compile Include="BridgeTcpListenerLifecycle.cs"' not in raw:
            raw = raw.replace(b'<Compile Include="BridgeUiUpdates.cs" />',
                              b'<Compile Include="BridgeUiUpdates.cs" />\n'
                              b'    <Compile Include="BridgeTcpListenerLifecycle.cs" />')
        if b'<Compile Include="BridgeTempWorkspace.cs"' not in raw:
            raw = raw.replace(b'<Compile Include="BridgeTcpListenerLifecycle.cs" />',
                              b'<Compile Include="BridgeTcpListenerLifecycle.cs" />\n'
                              b'    <Compile Include="BridgeTempWorkspace.cs" />')
        if b'<Compile Include="BridgeFfmpegDiscovery.cs"' not in raw:
            raw = raw.replace(b'<Compile Include="BridgeTempWorkspace.cs" />',
                              b'<Compile Include="BridgeTempWorkspace.cs" />\n'
                              b'    <Compile Include="BridgeFfmpegDiscovery.cs" />')
        self.bridge_project = self.write("xupertv-desktop/bridge/XuperTvBridge.csproj", raw)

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

    def test_plan_records_ordered_explicit_compile_source_identities(self):
        bridge = crossbuild.source_plan(self.root)["bridge"]
        self.assertEqual(bridge["compile_inputs"], [
            {"path": source.relative_to(self.root).as_posix(),
             "bytes": len(source.read_bytes()),
             "sha256": hashlib.sha256(source.read_bytes()).hexdigest()}
            for source in (self.bridge_source, self.audio_source, self.encoder_source, self.readiness_source, self.http_source,
                           self.session_source, self.retirement_source, self.lifecycle_source,
                           self.file_reads_source, self.ui_source, self.listener_source, self.workspace_source, self.discovery_source)
        ])

    def test_canonical_project_requires_all_compile_members(self):
        original = self.bridge_project.read_bytes()
        for required in ("XuperTvBridge.cs", "BridgeAudioMapping.cs", "BridgeEncoderArguments.cs",
                         "BridgeHlsReadiness.cs", "BridgeHttpResponse.cs", "BridgeSessionPolicy.cs",
                         "BridgeSessionRetirement.cs", "BridgeFfmpegLifecycle.cs", "BridgeHlsFileReads.cs",
                         "BridgeUiUpdates.cs", "BridgeTcpListenerLifecycle.cs",
                         "BridgeTempWorkspace.cs", "BridgeFfmpegDiscovery.cs"):
            declaration = f'<Compile Include="{required}" />'.encode("ascii")
            self.assertIn(declaration, original)
            with self.subTest(required=required):
                self.bridge_project.write_bytes(original.replace(declaration, b""))
                with self.assertRaisesRegex(ValueError, "compile source"):
                    crossbuild.source_plan(self.root)

    def test_unexpected_compile_sequence_is_not_admitted(self):
        original = self.bridge_project.read_bytes()
        changed = original.replace(b"BridgeTempWorkspace.cs", b"__WORKSPACE__").replace(
            b"BridgeFfmpegDiscovery.cs", b"BridgeTempWorkspace.cs").replace(
            b"__WORKSPACE__", b"BridgeFfmpegDiscovery.cs")
        self.bridge_project.write_bytes(changed)
        with self.assertRaisesRegex(ValueError, "compile source"):
            crossbuild.source_plan(self.root)

    def test_extra_or_nonliteral_compile_members_fail(self):
        original = self.bridge_project.read_bytes()
        expected = b'<Compile Include="BridgeFfmpegDiscovery.cs" />'
        for extra in (
            b'<Compile Include="" />',
            b'<Compile Include="*.cs" />',
            b'<Compile Include="bridgeffmpegdiscovery.cs" />',
            b'<Compile Include="sub/BridgeFfmpegDiscovery.cs" />',
            b'<Compile Include="BridgeFfmpegDiscovery.cs" Condition="false" />',
            b'<Compile Include="BridgeFfmpegDiscovery.cs"><Link>Other.cs</Link></Compile>',
            expected + b'<Compile Include="More.cs" />',
            expected + expected,
        ):
            with self.subTest(extra=extra):
                self.bridge_project.write_bytes(original.replace(expected, extra))
                with self.assertRaisesRegex(ValueError, "compile source"):
                    crossbuild.source_plan(self.root)

    def test_missing_companion_source_fails_even_if_declared(self):
        for source in (self.audio_source, self.encoder_source, self.readiness_source, self.http_source,
                           self.session_source, self.retirement_source, self.lifecycle_source,
                           self.file_reads_source, self.ui_source, self.listener_source, self.workspace_source, self.discovery_source):
            with self.subTest(source=source):
                raw = source.read_bytes()
                source.unlink()
                with self.assertRaisesRegex(ValueError, "Missing or indirect Desktop compile source"):
                    crossbuild.source_plan(self.root)
                source.write_bytes(raw)

    def test_plan_records_the_projects_that_control_the_build(self):
        result = crossbuild.source_plan(self.root)
        data = self.bridge_project.read_bytes()
        self.assertEqual(result["bridge"]["project"], {
            "path": self.bridge_project.relative_to(self.root).as_posix(),
            "bytes": len(data),
            "sha256": hashlib.sha256(data).hexdigest(),
        })

    def test_plan_does_not_need_a_historical_installer_checkout(self):
        plan = crossbuild.source_plan(self.root)
        self.write("xupertv-desktop/installer/XuperTvInstaller.cs", b"historical source decoy")
        self.write("xupertv-desktop/installer/XuperTvInstaller.csproj", b"historical project decoy")
        self.assertEqual(crossbuild.source_plan(self.root), plan)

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

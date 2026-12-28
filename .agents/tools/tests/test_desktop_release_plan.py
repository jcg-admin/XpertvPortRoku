"""Comprueba la receta sin emitir EXE, restaurar ni invocar MSBuild."""

import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest


ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "build/desktop"))
import crossbuild


class DesktopReleasePlanTest(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name).resolve()
        self.env = dict(os.environ, GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull)
        bridge = Path("xupertv-desktop/bridge")
        for name in ("XuperTvBridge.cs", "XuperTvBridge.csproj", "BridgeAudioMapping.cs",
                     "BridgeAudioProbe.cs", "BridgeEncoderArguments.cs", "BridgeHlsReadiness.cs",
                     "BridgeHttpRequest.cs", "BridgeHttpResponse.cs",
                     "BridgeSessionPolicy.cs", "BridgeSessionRetirement.cs", "BridgeFfmpegLifecycle.cs",
                     "BridgeHlsFileReads.cs", "BridgeUiUpdates.cs",
                     "BridgeTcpListenerLifecycle.cs", "BridgeClientConnection.cs", "BridgeLanAddress.cs", "BridgePortStatus.cs",
                     "BridgeTempWorkspace.cs", "BridgeFfmpegDiscovery.cs", "BridgeEncoderProbe.cs"):
            relative = bridge / name
            source = ROOT / relative
            target = self.root / relative
            target.parent.mkdir(parents=True, exist_ok=True)
            content = source.read_bytes() if source.exists() else b"// Companion source fixture\n"
            if name.endswith(".csproj") and b'<Compile Include="BridgeAudioMapping.cs"' not in content:
                content = content.replace(b'<Compile Include="XuperTvBridge.cs" />',
                                          b'<Compile Include="XuperTvBridge.cs" />\n'
                                          b'    <Compile Include="BridgeAudioMapping.cs" />')
            if name.endswith(".csproj") and b'<Compile Include="BridgeEncoderArguments.cs"' not in content:
                content = content.replace(b'<Compile Include="BridgeAudioMapping.cs" />',
                                          b'<Compile Include="BridgeAudioMapping.cs" />\n'
                                          b'    <Compile Include="BridgeEncoderArguments.cs" />')
            if name.endswith(".csproj") and b'<Compile Include="BridgeHlsReadiness.cs"' not in content:
                content = content.replace(b'<Compile Include="BridgeEncoderArguments.cs" />',
                                          b'<Compile Include="BridgeEncoderArguments.cs" />\n'
                                          b'    <Compile Include="BridgeHlsReadiness.cs" />')
            if name.endswith(".csproj") and b'<Compile Include="BridgeHttpResponse.cs"' not in content:
                content = content.replace(b'<Compile Include="BridgeHlsReadiness.cs" />',
                                          b'<Compile Include="BridgeHlsReadiness.cs" />\n'
                                          b'    <Compile Include="BridgeHttpResponse.cs" />')
            if name.endswith(".csproj") and b'<Compile Include="BridgeSessionPolicy.cs"' not in content:
                content = content.replace(b'<Compile Include="BridgeHttpResponse.cs" />',
                                          b'<Compile Include="BridgeHttpResponse.cs" />\n'
                                          b'    <Compile Include="BridgeSessionPolicy.cs" />')
            if name.endswith(".csproj") and b'<Compile Include="BridgeSessionRetirement.cs"' not in content:
                content = content.replace(b'<Compile Include="BridgeSessionPolicy.cs" />',
                                          b'<Compile Include="BridgeSessionPolicy.cs" />\n'
                                          b'    <Compile Include="BridgeSessionRetirement.cs" />')
            if name.endswith(".csproj") and b'<Compile Include="BridgeFfmpegLifecycle.cs"' not in content:
                content = content.replace(b'<Compile Include="BridgeSessionRetirement.cs" />',
                                          b'<Compile Include="BridgeSessionRetirement.cs" />\n'
                                          b'    <Compile Include="BridgeFfmpegLifecycle.cs" />')
            if name.endswith(".csproj") and b'<Compile Include="BridgeHlsFileReads.cs"' not in content:
                content = content.replace(b'<Compile Include="BridgeFfmpegLifecycle.cs" />',
                                          b'<Compile Include="BridgeFfmpegLifecycle.cs" />\n'
                                          b'    <Compile Include="BridgeHlsFileReads.cs" />')
            if name.endswith(".csproj") and b'<Compile Include="BridgeUiUpdates.cs"' not in content:
                content = content.replace(b'<Compile Include="BridgeHlsFileReads.cs" />',
                                          b'<Compile Include="BridgeHlsFileReads.cs" />\n'
                                          b'    <Compile Include="BridgeUiUpdates.cs" />')
            if name.endswith(".csproj") and b'<Compile Include="BridgeTcpListenerLifecycle.cs"' not in content:
                content = content.replace(b'<Compile Include="BridgeUiUpdates.cs" />',
                                          b'<Compile Include="BridgeUiUpdates.cs" />\n'
                                          b'    <Compile Include="BridgeTcpListenerLifecycle.cs" />')
            if name.endswith(".csproj") and b'<Compile Include="BridgeTempWorkspace.cs"' not in content:
                content = content.replace(b'<Compile Include="BridgeTcpListenerLifecycle.cs" />',
                                          b'<Compile Include="BridgeTcpListenerLifecycle.cs" />\n'
                                          b'    <Compile Include="BridgeTempWorkspace.cs" />')
            if name.endswith(".csproj") and b'<Compile Include="BridgeFfmpegDiscovery.cs"' not in content:
                content = content.replace(b'<Compile Include="BridgeTempWorkspace.cs" />',
                                          b'<Compile Include="BridgeTempWorkspace.cs" />\n'
                                          b'    <Compile Include="BridgeFfmpegDiscovery.cs" />')
            target.write_bytes(content)
        self.git("init", "-q")
        self.git("config", "--local", "core.autocrlf", "false")
        self.git("add", "--all")
        self.git("-c", "user.name=Fixture", "-c", "user.email=fixture@example.invalid",
                 "-c", "core.hooksPath=.disabled-test-hooks", "commit", "-qm", "Record sources")
        self.head = self.git("rev-parse", "HEAD")

    def git(self, *args):
        return subprocess.check_output(["git", *args], cwd=self.root, env=self.env, text=True).strip()

    def test_recipe_is_revision_bound_and_cannot_execute(self):
        before = self.git("status", "--porcelain")
        plan = crossbuild.release_plan(self.root, self.head, "2.0.57")
        self.assertEqual(plan["git_revision"], self.head)
        self.assertEqual(plan["execution"], "NOT_AUTHORIZED")
        self.assertFalse(plan["built"])
        self.assertEqual(plan["outputs"], {
            "bridge": "XuperTV-Bridge-2.0.57.exe",
        })
        self.assertEqual([entry["path"] for entry in plan["bridge"]["compile_inputs"]], [
            "xupertv-desktop/bridge/XuperTvBridge.cs",
            "xupertv-desktop/bridge/BridgeAudioMapping.cs",
            "xupertv-desktop/bridge/BridgeAudioProbe.cs",
            "xupertv-desktop/bridge/BridgeEncoderArguments.cs",
            "xupertv-desktop/bridge/BridgeHlsReadiness.cs",
            "xupertv-desktop/bridge/BridgeHttpRequest.cs",
            "xupertv-desktop/bridge/BridgeHttpResponse.cs",
            "xupertv-desktop/bridge/BridgeSessionPolicy.cs",
            "xupertv-desktop/bridge/BridgeSessionRetirement.cs",
            "xupertv-desktop/bridge/BridgeFfmpegLifecycle.cs",
            "xupertv-desktop/bridge/BridgeHlsFileReads.cs",
            "xupertv-desktop/bridge/BridgeUiUpdates.cs",
            "xupertv-desktop/bridge/BridgeTcpListenerLifecycle.cs",
            "xupertv-desktop/bridge/BridgeClientConnection.cs",
            "xupertv-desktop/bridge/BridgeLanAddress.cs",
            "xupertv-desktop/bridge/BridgePortStatus.cs",
            "xupertv-desktop/bridge/BridgeTempWorkspace.cs",
            "xupertv-desktop/bridge/BridgeFfmpegDiscovery.cs",
            "xupertv-desktop/bridge/BridgeEncoderProbe.cs",
        ])
        self.assertFalse(any("XprChannelPackage" in flag for flag in plan["bridge"]["msbuild_arguments"]))
        self.assertNotIn("installer", plan)
        self.assertNotIn("installer_resource", plan)
        self.assertNotIn("-p:XprDesktopBuildAuthorized=true", str(plan))
        self.assertEqual(self.git("status", "--porcelain"), before)
        self.assertFalse((self.root / "dist").exists())

    def test_bridge_release_name_must_match_project_version(self):
        self.assertEqual(crossbuild.source_plan(self.root)["bridge"]["version"], "2.0.57")
        with self.assertRaisesRegex(ValueError, "project version"):
            crossbuild.release_plan(self.root, self.head, "2.0.58")

    @unittest.skipUnless(os.environ.get("XPR_BRIDGE_OFFLINE_LAB"),
                         "Requires the verified SDK and net48 archives in an offline lab")
    def test_native_offline_restore_resolve_and_build_denial(self):
        lab = Path(os.environ["XPR_BRIDGE_OFFLINE_LAB"])
        sdk = lab / "sdk"
        work = self.root / "offline lab"
        for name in ("obj", "out", "feed", "packages", "home", "runtime"):
            (work / name).mkdir(parents=True, mode=0o700)
        config = work / "NuGet.Config"
        config.write_text("<configuration><packageSources><clear/></packageSources></configuration>")
        framework = lab / "ref" / "build" / ".NETFramework" / "v4.8"
        env = dict(os.environ, XDG_RUNTIME_DIR=str(work / "runtime"), HOME=str(work / "home"),
                   DOTNET_CLI_HOME=str(work / "home"), XDG_DATA_HOME=str(work / "home"),
                   NUGET_PACKAGES=str(work / "packages"), DOTNET_CLI_TELEMETRY_OPTOUT="1",
                   DOTNET_NOLOGO="1", DOTNET_MULTILEVEL_LOOKUP="0", DOTNET_ROOT=str(sdk))
        project = self.root / "xupertv-desktop/bridge/XuperTvBridge.csproj"
        options = [
            f"-p:FrameworkPathOverride={framework}", f"-p:TargetFrameworkRootPath={lab / 'ref/build'}/",
            f"-p:RestoreConfigFile={config}", f"-p:RestoreSources={work / 'feed'}",
            "-p:RestoreFallbackFolders=", "-p:NuGetAudit=false",
            f"-p:BaseIntermediateOutputPath={work / 'obj'}/", f"-p:OutputPath={work / 'out'}/",
            "-p:ImportDirectoryBuildProps=false", "-p:ImportDirectoryBuildTargets=false",
        ]
        def msbuild(*args):
            return subprocess.run(
                [str(sdk / "dotnet"), str(sdk / "sdk/8.0.428/MSBuild.dll"), str(project),
                 "-nologo", *options, *args], cwd=self.root, env=env, check=False,
                text=True, capture_output=True, timeout=60)
        import json
        evaluated = msbuild("-getItem:Compile")
        self.assertEqual(evaluated.returncode, 0, evaluated.stdout + evaluated.stderr)
        paths = [Path(item["FullPath"]) for item in json.loads(evaluated.stdout)["Items"]["Compile"]]
        self.assertEqual(paths, [project.with_suffix(".cs"), project.with_name("BridgeAudioMapping.cs"),
                                 project.with_name("BridgeAudioProbe.cs"),
                                 project.with_name("BridgeEncoderArguments.cs"),
                                 project.with_name("BridgeHlsReadiness.cs"),
                                 project.with_name("BridgeHttpRequest.cs"),
                                 project.with_name("BridgeHttpResponse.cs"),
                                 project.with_name("BridgeSessionPolicy.cs"),
                                 project.with_name("BridgeSessionRetirement.cs"),
                                 project.with_name("BridgeFfmpegLifecycle.cs"),
                                 project.with_name("BridgeHlsFileReads.cs"),
                                 project.with_name("BridgeUiUpdates.cs"),
                                 project.with_name("BridgeTcpListenerLifecycle.cs"),
                                 project.with_name("BridgeClientConnection.cs"),
                                 project.with_name("BridgeLanAddress.cs"),
                                 project.with_name("BridgePortStatus.cs"),
                                 project.with_name("BridgeTempWorkspace.cs"),
                                 project.with_name("BridgeFfmpegDiscovery.cs"),
                                 project.with_name("BridgeEncoderProbe.cs")])

        restored = msbuild("-t:Restore")
        self.assertEqual(restored.returncode, 0, restored.stdout + restored.stderr)
        resolution = msbuild("-t:ResolveReferences", "-getItem:ReferencePath")
        self.assertEqual(resolution.returncode, 0, resolution.stdout + resolution.stderr)
        paths = [Path(item["FullPath"]) for item in json.loads(resolution.stdout)["Items"]["ReferencePath"]]
        self.assertGreaterEqual(len(paths), 6)
        self.assertTrue(all(path.is_file() and path.is_relative_to(framework) for path in paths), paths)
        for target in ("Build", "CoreCompile", "CopyFilesToOutputDirectory"):
            denied = msbuild("-t:" + target)
            self.assertNotEqual(denied.returncode, 0, denied.stdout)
            self.assertIn("Desktop build requires explicit authorization", denied.stdout + denied.stderr)
        self.assertFalse(list((work / "out").rglob("*.exe")))
        self.assertFalse(list((work / "obj").rglob("*.exe")))

    def test_rejects_dirty_worktree_and_unrelated_revision(self):
        with self.assertRaisesRegex(ValueError, "revision"):
            crossbuild.release_plan(self.root, "a" * 40, "2.0.57")
        (self.root / "xupertv-desktop/bridge/XuperTvBridge.cs").write_text("different")
        with self.assertRaisesRegex(ValueError, "clean"):
            crossbuild.release_plan(self.root, self.head, "2.0.57")

    def test_rejects_unsafe_or_invalid_assembly_versions(self):
        for version in ("../2.0.57", "2.0", "2.0.65535", "2.0.57;flag"):
            with self.subTest(version=version), self.assertRaisesRegex(ValueError, "version"):
                crossbuild.release_plan(self.root, self.head, version)

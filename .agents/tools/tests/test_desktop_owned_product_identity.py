"""Contratos de fuente para identidad e ingreso de recursos Desktop."""

from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[3] / "xupertv-desktop"


class OwnedDesktopProductIdentityTest(unittest.TestCase):
    def test_bridge_title_comes_from_its_assembly_without_protocol_changes(self):
        source = (ROOT / "bridge/XuperTvBridge.cs").read_text(encoding="utf-8")
        self.assertIn('this.Text = "XuperTV Bridge', source)
        self.assertIn("typeof(BridgeForm).Assembly.GetName().Version", source)
        self.assertNotIn("v47 Edición Manguangua", source)
        for preserved in ("wastrike", "XuperTV-Puente-PC", "X-XuperTV-Sid"):
            self.assertIn(preserved, source)

    def test_installer_version_is_separate_from_channel_build(self):
        source = (ROOT / "installer/XuperTvInstaller.cs").read_text(encoding="utf-8")
        self.assertIn('this.Text = "XuperTV Installer', source)
        self.assertIn("typeof(MainForm).Assembly.GetName().Version", source)
        self.assertIn("ReadEmbeddedBuildVersion()", source)
        self.assertNotIn("Edición Manguangua", source)

    def test_installer_uses_only_the_build_bound_embedded_resource(self):
        source = (ROOT / "installer/XuperTvInstaller.cs").read_text(encoding="utf-8")
        read = source.split("private byte[] GetPackageBytes", 1)[1].split("\n        }", 1)[0]
        self.assertIn("GetManifestResourceStream(EmbeddedZipResourceName)", read)
        self.assertNotIn("File.", read)
        self.assertNotIn("packageSelection", read)
        for removed in ("OpenFileDialog", "CheckGitHubUpdate", "raw.githubusercontent.com",
                        "DownloadUpdateBytes", "GitHubZipUrls"):
            self.assertNotIn(removed, source)

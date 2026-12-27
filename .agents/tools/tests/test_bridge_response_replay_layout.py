"""Ejecuta la extracción real con un SDK inerte, sin red."""

from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

from desktop_layout_fixtures import remove_staged, stage_bridge, stage_installer

ROOT = Path(__file__).resolve().parents[3]


class BridgeResponseReplayLayoutTests(unittest.TestCase):
    legacy = "xupertv-roku/installer/XuperTvBridge.cs"
    current = "xupertv-desktop/bridge/XuperTvBridge.cs"
    entry = "tests/desktop/bridge_json_result"
    component = "bridge"

    def setUp(self):
        lab = tempfile.TemporaryDirectory(prefix="bridge response test ")
        self.addCleanup(lab.cleanup)
        self.root = Path(lab.name).resolve()
        self.copy(".agents/tools/desktop_source_layout.py")
        for name in ("replay.py", "Replay.cs"):
            self.copy(f"{self.entry}/{name}")
        self.sdk = self.root / "sdk"
        self.sdk.mkdir()
        dotnet = self.sdk / "dotnet"
        dotnet.write_text(
            '#!/usr/bin/env bash\nset -eu\n'
            'mkdir -p "$DOTNET_CLI_HOME"\n'
            'echo called >> "$DOTNET_CLI_HOME/../sdk-calls.log"\n',
        )
        dotnet.chmod(0o755)

    def copy(self, original):
        path = self.root / original
        path.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / original, path)

    def stage(self, path):
        materialize = stage_bridge if self.component == "bridge" else stage_installer
        return materialize(self.root, path)

    def replay(self, label):
        output = self.root / label
        result = subprocess.run(
            [sys.executable, "-B", str(self.root / self.entry / "replay.py"),
             str(self.sdk), str(output)],
            capture_output=True, text=True, timeout=15,
        )
        return result, output

    def test_layouts_preserve_extraction(self):
        staged = self.stage(self.legacy)
        legacy, legacy_out = self.replay("legacy")
        self.assertEqual(legacy.returncode, 0, legacy.stderr)
        self.assertEqual((legacy_out / "sdk-calls.log").read_text().splitlines(), ["called"] * 2)
        remove_staged(staged)
        self.stage(self.current)
        current, current_out = self.replay("current")
        self.assertEqual(current.returncode, 0, current.stderr)
        self.assertEqual((current_out / "sdk-calls.log").read_text().splitlines(), ["called"] * 2)
        self.assertEqual(legacy.stdout, current.stdout)
        self.assertEqual((legacy_out / "Declarations.cs").read_bytes(),
                         (current_out / "Declarations.cs").read_bytes())

    def test_duplicate_rejected_before_sdk(self):
        self.stage(self.legacy)
        self.stage(self.current)
        result, out = self.replay("duplicate")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(f"Expected exactly one {self.component} source", result.stderr)
        self.assertFalse((out / "sdk-calls.log").exists())


class InstallerManifestReplayLayoutTests(BridgeResponseReplayLayoutTests):
    legacy = "xupertv-roku/installer/XuperTvInstaller.cs"
    current = "xupertv-desktop/installer/XuperTvInstaller.cs"
    entry = "tests/desktop/d04_manifest_text"
    component = "installer"


class InstallerSelectionReplayLayoutTests(InstallerManifestReplayLayoutTests):
    entry = "tests/desktop/d04_selection_replay"


@unittest.skipUnless(Path("/proc/self/fd").is_dir(), "replay requires Linux procfs")
class BridgeReadLifetimeReplayLayoutTests(BridgeResponseReplayLayoutTests):
    entry = "tests/desktop/bridge_read_lifetime"


class BridgeMetadataReplayLayoutTests(BridgeResponseReplayLayoutTests):
    entry = "tests/desktop/d03_metadata_boundary"


class BridgeDuplicateStreamReplayLayoutTests(BridgeResponseReplayLayoutTests):
    entry = "tests/desktop/d03_duplicate_stream"


if __name__ == "__main__":
    unittest.main()

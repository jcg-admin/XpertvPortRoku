"""Ejecuta la extracción real con un SDK inerte, sin red."""

from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[3]
LEGACY = "xupertv-roku/installer/XuperTvBridge.cs"
CURRENT = "desktop/bridge/XuperTvBridge.cs"
REPLAY = "tests/desktop/bridge_json_result"


class BridgeResponseReplayLayoutTests(unittest.TestCase):
    def setUp(self):
        lab = tempfile.TemporaryDirectory(prefix="bridge response test ")
        self.addCleanup(lab.cleanup)
        self.root = Path(lab.name).resolve()
        self.copy(".agents/tools/desktop_source_layout.py")
        for name in ("replay.py", "Replay.cs"):
            self.copy(f"{REPLAY}/{name}")
        self.sdk = self.root / "sdk"
        self.sdk.mkdir()
        dotnet = self.sdk / "dotnet"
        dotnet.write_text(
            '#!/usr/bin/env bash\nset -eu\n'
            'mkdir -p "$DOTNET_CLI_HOME"\n'
            'echo called >> "$DOTNET_CLI_HOME/../sdk-calls.log"\n',
        )
        dotnet.chmod(0o755)

    def copy(self, original, target=None):
        path = self.root / (target or original)
        path.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / original, path)

    def replay(self, label):
        output = self.root / label
        result = subprocess.run(
            [sys.executable, "-B", str(self.root / REPLAY / "replay.py"),
             str(self.sdk), str(output)],
            capture_output=True, text=True, timeout=15,
        )
        return result, output

    def test_layouts_preserve_extraction(self):
        self.copy(LEGACY)
        legacy, legacy_out = self.replay("legacy")
        self.assertEqual(legacy.returncode, 0, legacy.stderr)
        self.assertEqual((legacy_out / "sdk-calls.log").read_text().splitlines(), ["called"] * 2)
        (self.root / LEGACY).unlink()
        self.copy(LEGACY, CURRENT)
        current, current_out = self.replay("current")
        self.assertEqual(current.returncode, 0, current.stderr)
        self.assertEqual((current_out / "sdk-calls.log").read_text().splitlines(), ["called"] * 2)
        self.assertEqual(legacy.stdout, current.stdout)
        self.assertEqual((legacy_out / "Declarations.cs").read_bytes(),
                         (current_out / "Declarations.cs").read_bytes())

    def test_duplicate_rejected_before_sdk(self):
        self.copy(LEGACY)
        self.copy(LEGACY, CURRENT)
        result, out = self.replay("duplicate")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Expected exactly one bridge source", result.stderr)
        self.assertFalse((out / "sdk-calls.log").exists())


if __name__ == "__main__":
    unittest.main()

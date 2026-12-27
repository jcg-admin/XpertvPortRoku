"""Verifica la ubicación sin invocar el compilador ni el servicio."""

from pathlib import Path
import runpy
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch


ROOT = Path(__file__).resolve().parents[3]
HARNESS = "tests/desktop/bridge_http_loopback/replay.py"
HELPER = ".agents/tools/desktop_source_layout.py"
LEGACY = "xupertv-roku/installer/XuperTvBridge.cs"
STANDALONE = "xupertv-desktop/bridge/XuperTvBridge.cs"


class BridgeHttpLoopbackLayoutTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.addCleanup(setattr, sys, "path", sys.path[:])
        for name in (HARNESS, HELPER):
            destination = self.root / name
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / name, destination)

    def stage(self, layouts, label):
        for layout in layouts:
            target = self.root / layout
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / STANDALONE, target)
        output = self.root / label
        runner = runpy.run_path(str(self.root / HARNESS))
        with patch.object(sys, "argv", [HARNESS, str(self.root), str(output)]):
            with patch.object(subprocess, "run", return_value=subprocess.CompletedProcess([], 0)) as launch:
                try:
                    runner["main"]()
                except (OSError, ValueError) as error:
                    return error, launch.call_count
        return (output / "Declarations.cs").read_bytes(), launch.call_count

    def test_both_layouts_generate_identical_declarations(self):
        legacy, count = self.stage((LEGACY,), "old")
        self.assertEqual(count, 2)
        (self.root / LEGACY).unlink()
        current, count = self.stage((STANDALONE,), "new")
        self.assertEqual(count, 2)
        self.assertEqual(legacy, current)

    def test_ambiguity_stops_before_any_process(self):
        error, count = self.stage((LEGACY, STANDALONE), "duplicate")
        self.assertIsInstance(error, ValueError)
        self.assertIn("Expected exactly one bridge source", str(error))
        self.assertEqual(count, 0)

"""Verifica el consumidor de rutas sin ejecutar .NET ni FFmpeg."""

import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

from desktop_layout_fixtures import remove_staged, stage_bridge

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from roku.source_locator import BRIDGE_TASK, current_product

ROOT = Path(__file__).resolve().parents[3]
LEGACY = "xupertv-roku/installer/XuperTvBridge.cs"
STANDALONE = "xupertv-desktop/bridge/XuperTvBridge.cs"


class DeadlineSourceLayoutTests(unittest.TestCase):
    def setUp(self):
        lab = tempfile.TemporaryDirectory(prefix="xpr-deadline-layout-")
        self.addCleanup(lab.cleanup)
        self.lab = Path(lab.name)
        self.sdk = self.lab / "dotnet"
        runner = """#!/bin/sh
set -eu
if test "$1" = Fixture.dll; then
cat <<'END'
Ready read just before the local deadline can publish
Ready read crossing the local deadline cannot publish
cancel-probe 0 0 0 0 False
fail 0 6 502 0 False
fast 0 1 200 0 False
late 15600 2 502 1 False
timeout 15600 2 502 1 False
stop 120 1 0 0 False
replace 120 1 0 0 False
shutdown 120 1 0 0 False
END
else
cp Program.cs "$XPR_TRACE"
fi
"""
        self.sdk.write_text(runner)
        self.sdk.chmod(0o755)
        for path in (".agents/tools/deadline.py", ".agents/tools/project_management_source_paths.py",
                     ".agents/tools/desktop_source_layout.py", ".agents/tools/roku/source_locator.py",
                     "build/roku-only/semantic/runtime_source_moves.json",
                     "build/roku-only/semantic/component_names.json",
                     "build/roku-only/semantic/source_names.json"):
            self.copy(path, path)
        source = current_product(ROOT, BRIDGE_TASK).relative_to(ROOT)
        self.copy(source, "xupertv-roku/components/bridge/BridgeTask.brs")
        self.bridge = source

    def copy(self, path, target):
        dest = self.lab / target
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / path, dest)
        return dest

    def replay(self, label):
        trace = self.lab / label
        env = dict(os.environ, PATH=f"{self.lab}:{os.environ['PATH']}", XPR_TRACE=str(trace))
        cmd = [sys.executable, "-B", str(self.lab / ".agents/tools/deadline.py")]
        return subprocess.run(cmd, env=env, capture_output=True, text=True, timeout=15), trace

    def test_both_layouts_feed_the_same_source_to_compiler(self):
        staged = stage_bridge(self.lab, LEGACY)
        old, old_trace = self.replay("legacy.cs")
        self.assertEqual(old.returncode, 0, old.stderr)
        remove_staged(staged)
        shutil.rmtree(self.lab / "xupertv-roku")
        (self.lab / "xupertv-app/src").mkdir(parents=True)
        (self.lab / "xupertv-app/src/manifest").touch()
        self.copy(self.bridge, f"xupertv-lib/src/{BRIDGE_TASK}")
        stage_bridge(self.lab, STANDALONE)
        new, new_trace = self.replay("standalone.cs")
        self.assertEqual(new.returncode, 0, new.stderr)
        self.assertEqual(old_trace.read_bytes(), new_trace.read_bytes())

    def test_duplicate_roku_task_does_not_reach_the_compiler(self):
        stage_bridge(self.lab, STANDALONE)
        self.copy(self.bridge, f"xupertv-roku/{BRIDGE_TASK}")
        duplicate, trace = self.replay("duplicate-roku.cs")
        self.assertNotEqual(duplicate.returncode, 0)
        self.assertIn("ambiguous product source", duplicate.stderr)
        self.assertFalse(trace.exists())

    def test_duplicate_sources_do_not_reach_the_compiler(self):
        stage_bridge(self.lab, LEGACY)
        stage_bridge(self.lab, STANDALONE)
        duplicate, trace = self.replay("duplicate.cs")
        self.assertNotEqual(duplicate.returncode, 0)
        self.assertIn("Expected exactly one bridge source", duplicate.stderr)
        self.assertFalse(trace.exists())

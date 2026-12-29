"""Comprueba el primer push sin usar GitHub ni construir paquetes."""

from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
import unittest

ROOT = Path(__file__).resolve().parents[2]
ZERO = "0" * 40
ANCHOR = "98a92972d45d6b61147c30afd58fcdc67669dd9d"
PREVIOUS = "b" * 40


@unittest.skipUnless(shutil.which("sh"), "Requires a POSIX shell")
class VerifyEventTest(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory(prefix="push event ")
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        for name in ("verify_event.sh", "python_path.sh"):
            path = self.root / "build/ci" / name
            path.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / "build/ci" / name, path)
        helper = self.root / ".agents/tools/branch_flow.py"
        helper.parent.mkdir(parents=True)
        helper.write_text(f"print('{ANCHOR}')\n", encoding="utf-8")
        (self.root / "build/ci/verify.sh").write_bytes(b'#!/bin/sh\nprintf "%s\\n" "$1"\n')

    def run_event(self, branch, before):
        return subprocess.run(
            ["sh", "build/ci/verify_event.sh", f"refs/heads/{branch}", before],
            cwd=self.root, capture_output=True, text=True, timeout=20,
        )

    def test_creation_uses_published_integration_anchor(self):
        for branch in ("develop", "test"):
            result = self.run_event(branch, ZERO)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(result.stdout.strip(), ANCHOR)

    def test_updates_preserve_previous_commit_and_other_creations_fail(self):
        for branch in ("develop", "test", "main", "xpr-coord-operational-milestone"):
            result = self.run_event(branch, PREVIOUS)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(result.stdout.strip(), PREVIOUS)
        for branch in ("main", "xpr-coord-operational-milestone", "work"):
            result = self.run_event(branch, ZERO)
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(result.stdout, "")

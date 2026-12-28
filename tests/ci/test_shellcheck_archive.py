"""Verifica la procedencia local de la herramienta de lint sin descargarla."""

import hashlib
import io
import os
from pathlib import Path
import platform
import shutil
import subprocess
import sys
import tarfile
from tempfile import TemporaryDirectory
import unittest


ROOT = Path(__file__).resolve().parents[2]
ARCHIVE = "shellcheck-v0.11.0.linux.x86_64.tar.xz"
MEMBER = "shellcheck-v0.11.0/shellcheck"
SCRIPT = b"""#!/bin/sh
: > "$STARTED"
if [ "$1" = --version ]; then printf '%s\n' 'version: 0.11.0'; exit 0; fi
printf '%s\n' "$@" > "$OBSERVED"
"""


@unittest.skipUnless(sys.platform == "linux" and platform.machine() == "x86_64"
                     and shutil.which("sh"),
                     "Requires Linux x64 and local POSIX tools")
class ShellcheckArchiveTest(unittest.TestCase):
    def setUp(self):
        temporary = TemporaryDirectory(prefix="shellcheck fixture ")
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        for part in ("build/ci", "build/toolchain"):
            (self.root / part).mkdir(parents=True)
        for path in ("build/ci/lint.sh", "build/ci/python_path.sh",
                     "build/toolchain/verify_archive.py", "build/toolchain/acquire_x02.py"):
            shutil.copyfile(ROOT / path, self.root / path)
        self.input = self.root / "archive input"
        self.input.mkdir()
        self.scratch = self.root / "private temporary"
        self.scratch.mkdir()
        self.started = self.root / "tool started"
        self.observed = self.root / "observed arguments"
        self.manifest = self.root / "build/ci/shellcheck-linux.sha256"

    def write_archive(self, *members):
        archive = self.input / ARCHIVE
        with tarfile.open(archive, "w:xz") as stream:
            for member in members or (MEMBER,):
                info = tarfile.TarInfo(member)
                info.mode = 0o755
                info.size = len(SCRIPT)
                stream.addfile(info, io.BytesIO(SCRIPT))
        self.manifest.write_text(
            f"{hashlib.sha256(archive.read_bytes()).hexdigest()}  {ARCHIVE}\n", encoding="ascii"
        )
        return archive

    def run_lint(self, *args):
        return subprocess.run(
            ["sh", str(self.root / "build/ci/lint.sh"), *args], cwd=self.root.parent,
            env=dict(os.environ, PYTHON=sys.executable, OBSERVED=str(self.observed),
                     TMPDIR=str(self.scratch), STARTED=str(self.started)),
            capture_output=True, text=True, timeout=15,
        )

    def test_verified_archive_executes_lint_and_cleans_private_snapshot(self):
        self.write_archive()
        result = self.run_lint("--archive-root", str(self.input))
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertTrue(self.started.is_file())
        args = self.observed.read_text().splitlines()
        self.assertEqual(args[:3], ["--norc", "-s", "sh"])
        self.assertIn(str(self.root / "build/ci/verify.sh"), args)
        self.assertEqual(list(self.scratch.iterdir()), [])

    def test_checksum_mismatch_never_executes_the_member(self):
        archive = self.write_archive()
        archive.write_bytes(archive.read_bytes() + b"changed")
        result = self.run_lint("--archive-root", str(self.input))
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("checksum_mismatch", result.stderr)
        self.assertFalse(self.started.exists())
        self.assertFalse(self.observed.exists())
        self.assertEqual(list(self.scratch.iterdir()), [])

    def test_wrong_member_is_not_executed_even_with_matching_archive_hash(self):
        self.write_archive("unrelated/shellcheck")
        result = self.run_lint("--archive-root", str(self.input))
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(MEMBER, result.stderr)
        self.assertFalse(self.started.exists())
        self.assertFalse(self.observed.exists())
        self.assertEqual(list(self.scratch.iterdir()), [])


    def test_duplicate_expected_member_is_rejected(self):
        self.write_archive(MEMBER, MEMBER)
        result = self.run_lint("--archive-root", str(self.input))
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(MEMBER, result.stderr)
        self.assertFalse(self.started.exists())
        self.assertFalse(self.observed.exists())
        self.assertEqual(list(self.scratch.iterdir()), [])

    def test_explicit_executable_keeps_existing_lint_route(self):
        tool = self.input / "local shellcheck"
        tool.write_bytes(SCRIPT)
        tool.chmod(0o700)
        result = self.run_lint(str(tool))
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("--norc", self.observed.read_text().splitlines())

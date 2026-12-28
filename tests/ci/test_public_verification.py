"""Prueba el límite público sin construir ni descargar herramientas."""

from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
import unittest


ROOT = Path(__file__).resolve().parents[2]
ENTRY = ROOT / "build/ci/verify.sh"


@unittest.skipUnless(shutil.which("sh") and shutil.which("git"), "Requires sh and Git")
class PublicVerificationTest(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory(prefix="public xpr verification ")
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.git("init", "-q")
        self.git("config", "user.name", "Fixture User")
        self.git("config", "user.email", "fixture@example.test")
        self.git("commit", "-q", "--allow-empty", "-m", "Base")
        self.base = self.git("rev-parse", "HEAD")
        self.git("commit", "-q", "--allow-empty", "-m", "Successor")

    def git(self, *args):
        return subprocess.check_output(["git", *args], cwd=self.root, text=True).strip()

    def run_entry(self, revision):
        script = self.root / "build/ci/verify.sh"
        script.parent.mkdir(parents=True)
        script.write_bytes(ENTRY.read_bytes())
        probe = self.root / "python probe"
        probe.write_bytes(
            b"#!/bin/sh\n"
            b"if [ \"$2\" = -c ]; then\n"
            b"    echo e79c2c9131831bb86ba0aeb19a9bca3dca6f738d\n"
            b"else\n    printf 'python %s\\n' \"$*\"\nfi\n"
        )
        probe.chmod(0o755)
        wrapper = self.root / "build/roku/plan_package.sh"
        wrapper.parent.mkdir()
        wrapper.write_bytes(b"#!/bin/sh\nprintf 'plan %s\\n' \"$*\"\n")
        self.git("add", ".")
        self.git("commit", "-q", "-m", "Add verification fixture")
        return subprocess.run(
            ["sh", "-c", 'PYTHON="$1" sh "$2" "$3"', "test",
             str(probe), str(script), revision], cwd=self.root.parent,
            capture_output=True, text=True, timeout=20,
        )

    def test_bad_base_is_rejected_before_running_any_check(self):
        self.assertTrue(ENTRY.is_file(), "Missing portable public verification")
        result = self.run_entry("0" * 40)
        self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
        self.assertIn("base", result.stderr.lower())
        self.assertNotIn("python ", result.stdout)

    def test_uses_existing_checks_and_never_calls_package(self):
        self.assertTrue(ENTRY.is_file(), "Missing portable public verification")
        result = self.run_entry(self.base)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn(".agents/tools/git_gate.py " + self.base + "..", result.stdout)
        self.assertIn("plan check-plan e79c2c9131831bb86ba0aeb19a9bca3dca6f738d", result.stdout)
        self.assertNotIn("plan package ", result.stdout)
        self.assertNotIn("provision.sh ", result.stdout)

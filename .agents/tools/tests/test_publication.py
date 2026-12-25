"""Pruebas sin red de la política local de publicación."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
import sys
from pathlib import Path as _ToolPath
sys.path.insert(0, str(_ToolPath(__file__).resolve().parents[1]))

ROOT = Path(__file__).resolve().parents[3]
OWN = "https://github.com/jcg-admin/XpertvPortRoku.git"
OTHER = "https://github.com/hgarpersonal-ops/XpertvPortRoku.git"


class Publication(unittest.TestCase):
    def git(self, *args):
        return subprocess.check_output(["git", *args], cwd=self.root, text=True).strip()

    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.git("init", "-q")
        shutil.copytree(ROOT / ".githooks", self.root / ".githooks")
        (self.root / ".agents/tools").mkdir(parents=True)
        shutil.copy(ROOT / ".agents/tools/publication.py", self.root / ".agents/tools")
        self.git("add", "--chmod=+x", ".githooks/pre-push")
        self.git("remote", "add", "origin", OWN)
        self.git("remote", "add", "upstream", OTHER)
        for _ in range(2):
            subprocess.run([sys.executable, "-B", ".agents/tools/publication.py", "install"],
                           cwd=self.root, check=True)

    def hook(self, remote, url, accepted=False):
        result = subprocess.run(["git", "hook", "run", "pre-push", "--", remote, url],
                                cwd=self.root, capture_output=True, text=True)
        self.assertEqual(result.returncode == 0, accepted, result.stderr)
        if not accepted:
            self.assertIn("G02", result.stderr)

    def check_policy(self, accepted):
        result = subprocess.run(
            [sys.executable, "-B", ".agents/tools/publication.py", "check"],
            cwd=self.root, capture_output=True, text=True)
        self.assertEqual(result.returncode == 0, accepted, result.stderr)
        return result

    def test_index_mode_required(self):
        self.git("update-index", "--chmod=-x", ".githooks/pre-push")
        result = self.check_policy(False)
        self.assertIn("100755", result.stderr)

    def test_missing_hook_rejected(self):
        (self.root / ".githooks/pre-push").unlink()
        self.check_policy(False)

    @unittest.skipIf(os.name == "nt", "POSIX mode is not visible on NTFS")
    def test_posix_mode_required(self):
        hook = self.root / ".githooks/pre-push"
        hook.chmod(0o644)
        self.check_policy(False)

    @unittest.skipIf(os.name == "nt", "Model of NTFS mode on POSIX")
    def test_windows_index_mode_model(self):
        hook = self.root / ".githooks/pre-push"
        hook.chmod(0o644)
        result = subprocess.run(
            [sys.executable, "-B", "-c",
             "import sys; sys.path.insert(0, '.agents/tools'); "
             "from publication import verify_hook; verify_hook('nt')"],
            cwd=self.root, capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.git("update-index", "--chmod=-x", ".githooks/pre-push")
        result = subprocess.run(
            [sys.executable, "-B", "-c",
             "import sys; sys.path.insert(0, '.agents/tools'); "
             "from publication import verify_hook; verify_hook('nt')"],
            cwd=self.root, capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("100755", result.stderr)

    def test_read_only(self):
        self.assertEqual(self.git("remote", "get-url", "upstream"), OTHER)
        self.assertEqual(self.git("remote", "get-url", "--push", "upstream"), "file:///dev/null")
        self.hook("origin", OWN, True)
        self.hook("upstream", OTHER)
        self.hook(OTHER, OTHER)
        self.hook("origin", OTHER)

    def test_extra_destination(self):
        self.git("remote", "set-url", "--add", "--push", "origin", OWN)
        self.git("remote", "set-url", "--add", "--push", "origin", OTHER)
        self.hook("origin", OWN)

    def test_rewrite(self):
        self.git("config", f"url.{OTHER}.pushInsteadOf", OWN)
        self.hook("origin", OWN)

    def test_unprotected_remote(self):
        self.git("remote", "add", "mirror", OTHER)
        self.hook("origin", OWN)

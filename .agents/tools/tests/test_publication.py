"""Pruebas sin red de la política local de publicación."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
from unittest.mock import patch
import sys
from pathlib import Path as _ToolPath
sys.path.insert(0, str(_ToolPath(__file__).resolve().parents[1]))

ROOT = Path(__file__).resolve().parents[3]
OWN = "https://github.com/jcg-admin/XpertvPortRoku.git"
BRANCH = "xpr-coord-operational-milestone"
REF = "refs/heads/" + BRANCH
ZERO = "0" * 40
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
        for name in ("publication.py", "integrate_bundles_publish.py", "git_gate.py"):
            shutil.copy(ROOT / ".agents/tools" / name, self.root / ".agents/tools")
        self.git("add", "--chmod=+x", ".githooks/pre-push")
        self.git("remote", "add", "origin", OWN)
        self.git("remote", "add", "upstream", OTHER)
        for _ in range(2):
            subprocess.run([sys.executable, "-B", ".agents/tools/publication.py", "install"],
                           cwd=self.root, check=True)

    def hook(self, remote, url, accepted=False, records=""):
        result = subprocess.run(["sh", ".githooks/pre-push", remote, url],
                                cwd=self.root, capture_output=True, input=records, text=True)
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

    def commit(self, message="Record local fixture"):
        env = {**os.environ,
               "GIT_AUTHOR_NAME": "Nestor Monroy",
               "GIT_AUTHOR_EMAIL": "46802445+NestorMonroy@users.noreply.github.com",
               "GIT_COMMITTER_NAME": "jcg-admin",
               "GIT_COMMITTER_EMAIL": "169318663+jcg-admin@users.noreply.github.com"}
        self.git("add", "-A")
        subprocess.run(["git", "-c", "core.hooksPath=.git/hooks", "commit", "-qm", message, "-m", "Exercise a real local Git object."], cwd=self.root, env=env, check=True)
        return self.git("rev-parse", "HEAD")

    def fixture(self):
        self.git("switch", "-qc", BRANCH)
        legacy = self.root / "XuperTV-v3-fixed.zip"
        legacy.write_text("Synthetic obsolete artifact", encoding="ascii")
        old = self.commit()
        bare = self.root.parent / (self.root.name + "-remote.git")
        self.addCleanup(shutil.rmtree, bare, True)
        subprocess.run(["git", "clone", "-q", "--bare", str(self.root), str(bare)], check=True)
        observed = self.git("ls-remote", str(bare), REF).split()[0]
        self.assertEqual(old, observed)
        legacy.unlink()
        return old, self.commit("Retire fixture archive")

    def test_authorized_fast_forward_and_raw_sha(self):
        old, new = self.fixture()
        for source in (REF, new):
            self.hook("origin", OWN, True, f"{source} {new} {REF} {old}\n")

    def test_valid_hook_input_survives_forced_text_newline_translation(self):
        old, new = self.fixture()
        real_run = subprocess.run

        def force_crlf_in_text_stdin(*args, **kwargs):
            # Modela el transporte de texto nativo de Windows sin requerirlo.
            value = kwargs.get("input")
            if kwargs.get("text") and isinstance(value, str):
                kwargs["input"] = value.replace("\n", "\r\n")
            return real_run(*args, **kwargs)

        with patch.object(subprocess, "run", side_effect=force_crlf_in_text_stdin):
            self.hook("origin", OWN, True, f"{REF} {new} {REF} {old}\n")

    def test_invalid_ranges_refspecs_and_empty_input(self):
        old, new = self.fixture()
        for records in (
            "", "bad protocol\n", f"{REF} {new} {REF} {old}",
            f"(delete) {ZERO} {REF} {old}\n", f"{REF} {new} {REF} {ZERO}\n",
            f"{REF} {old} {REF} {new}\n", f"{REF} {new} refs/heads/main {old}\n",
            f"refs/heads/main {new} {REF} {old}\n", f"{REF} {new} {REF} {old}\n" * 2,
            f"{REF} {'f' * 40} {REF} {old}\n",
        ):
            with self.subTest(records=records):
                self.hook("origin", OWN, records=records)

    def test_reject_restricted_path_whitespace_and_gate(self):
        _, old = self.fixture()
        for name, content, title in (("private.zip", "fixture\n", "Add fixture file"),
                                     ("tracked.txt", "trailing  \n", "Add fixture file"),
                                     ("normal.txt", "fixture\n", "invalid")):
            with self.subTest(name=name):
                self.git("reset", "--hard", old)
                (self.root / name).write_text(content, encoding="ascii")
                new = self.commit(title)
                self.hook("origin", OWN, records=f"{REF} {new} {REF} {old}\n")

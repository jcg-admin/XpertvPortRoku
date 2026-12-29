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

import integrate_bundles_publish as target

ROOT = Path(__file__).resolve().parents[3]
OWN = "https://github.com/jcg-admin/XpertvPortRoku.git"
BRANCH = "xpr-coord-operational-milestone"
REF = "refs/heads/" + BRANCH
ZERO = "0" * 40
OTHER = "https://github.com/hgarpersonal-ops/XpertvPortRoku.git"
DESTINATION_POLICY = "Revisar origen, destinos y hooks."


class Publication(unittest.TestCase):
    def git(self, *args):
        return subprocess.check_output(["git", *args], cwd=self.root, env=self.env, text=True).strip()

    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.env = {key: value for key, value in os.environ.items()
                    if not key.startswith("GIT_")}
        self.env.update(GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull,
                        PYTHONIOENCODING="utf-8", LC_ALL="C", LANG="C")
        self.git("init", "-q")
        self.git("config", "--local", "core.autocrlf", "true")
        shutil.copy2(ROOT / ".gitattributes", self.root / ".gitattributes")
        shutil.copytree(ROOT / ".githooks", self.root / ".githooks")
        (self.root / ".agents/tools").mkdir(parents=True)
        for name in ("publication.py", "integrate_bundles_publish.py", "git_gate.py"):
            shutil.copy(ROOT / ".agents/tools" / name, self.root / ".agents/tools")
        self.git("add", "--chmod=+x", ".githooks/pre-push")
        self.git("remote", "add", "origin", OWN)
        self.git("remote", "add", "upstream", OTHER)
        for _ in range(2):
            subprocess.run([sys.executable, "-B", ".agents/tools/publication.py", "install"],
                           cwd=self.root, env=self.env, check=True)

    def hook(self, remote, url, records=b"", *, reason=None):
        result = subprocess.run(["sh", ".githooks/pre-push", remote, url],
                                cwd=self.root, env=self.env, capture_output=True, input=records)
        stderr = result.stderr.decode("utf-8", errors="replace")
        self.assertEqual(result.returncode == 0, reason is None, stderr)
        if reason is not None:
            self.assertIn("G02: publicación bloqueada.", stderr)
            self.assertIn(reason, stderr)

    def check_policy(self, accepted):
        result = subprocess.run(
            [sys.executable, "-B", ".agents/tools/publication.py", "check"],
            cwd=self.root, env=self.env, capture_output=True, text=True)
        self.assertEqual(result.returncode == 0, accepted, result.stderr)
        return result

    def test_legacy_pr_entry_point_requires_work_branch_flow(self):
        result = subprocess.run(
            [sys.executable, "-B", ".agents/tools/publication.py", "pr",
             "refactor/portable-publication", "Review fixture"],
            cwd=self.root, env=self.env, capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("build/ci/branch_flow.sh pr", result.stderr)
        self.assertIn("develop", result.stderr)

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
            cwd=self.root, env=self.env, capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.git("update-index", "--chmod=-x", ".githooks/pre-push")
        result = subprocess.run(
            [sys.executable, "-B", "-c",
             "import sys; sys.path.insert(0, '.agents/tools'); "
             "from publication import verify_hook; verify_hook('nt')"],
            cwd=self.root, env=self.env, capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("100755", result.stderr)

    def test_read_only(self):
        self.assertEqual(self.git("remote", "get-url", "upstream"), OTHER)
        self.assertEqual(self.git("remote", "get-url", "--push", "upstream"), "file:///dev/null")
        self.hook("upstream", OTHER, reason=DESTINATION_POLICY)
        self.hook(OTHER, OTHER, reason=DESTINATION_POLICY)
        self.hook("origin", OTHER, reason=DESTINATION_POLICY)

    def test_extra_destination(self):
        self.git("remote", "set-url", "--add", "--push", "origin", OWN)
        self.git("remote", "set-url", "--add", "--push", "origin", OTHER)
        self.hook("origin", OWN, reason=DESTINATION_POLICY)

    def test_rewrite(self):
        self.git("config", f"url.{OTHER}.pushInsteadOf", OWN)
        self.hook("origin", OWN, reason=DESTINATION_POLICY)

    def test_unprotected_remote(self):
        self.git("remote", "add", "mirror", OTHER)
        self.hook("origin", OWN, reason=DESTINATION_POLICY)

    def commit(self, message="Record local fixture"):
        env = {**self.env,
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
        subprocess.run(["git", "clone", "-q", "--bare", str(self.root), str(bare)], env=self.env, check=True)
        observed = self.git("ls-remote", str(bare), REF).split()[0]
        self.assertEqual(old, observed)
        legacy.unlink()
        return old, self.commit("Retire fixture archive")

    def test_authorized_fast_forward_and_raw_sha(self):
        old, new = self.fixture()
        for source in (REF, new):
            self.hook("origin", OWN, f"{source} {new} {REF} {old}\n".encode("ascii"))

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
            self.hook("origin", OWN, f"{REF} {new} {REF} {old}\n".encode("ascii"))

    def test_publication_range_reads_utf8_under_legacy_parent_encoding(self):
        _, old = self.fixture()
        (self.root / "normal.txt").write_bytes(b"Fixture data\n")
        new = self.commit("invalid")
        with patch.dict(os.environ, {**self.env, "PYTHONIOENCODING": "utf-8"}, clear=True):
            git, options = target.publication_commands(self.root)
            with patch.object(subprocess, "_text_encoding", return_value="cp1252"):
                with self.assertRaises(subprocess.CalledProcessError) as rejected:
                    target.verify_publication_range(git, options, old, new)
            raw = git("ls-tree", "-r", "-z", new, raw=True)
        self.assertEqual(rejected.exception.returncode, 1)
        self.assertIn("El asunto debe comenzar con mayúscula", rejected.exception.stdout)
        self.assertIn("Revisión humana pendiente", rejected.exception.stdout)
        self.assertIsInstance(raw, bytes)
        self.assertIn(b"normal.txt\0", raw)

    def test_publication_child_ignores_inherited_legacy_stream_encoding(self):
        _, old = self.fixture()
        (self.root / "normal.txt").write_bytes(b"Fixture data\n")
        new = self.commit("invalid")
        with patch.dict(os.environ, {**self.env, "PYTHONIOENCODING": "cp1252"}, clear=True):
            git, options = target.publication_commands(self.root)
            with self.assertRaises(subprocess.CalledProcessError) as rejected:
                target.verify_publication_range(git, options, old, new)
        self.assertIn("El asunto debe comenzar con mayúscula", rejected.exception.stdout)

    def test_pre_push_emits_utf8_under_legacy_stream_encoding(self):
        _, old = self.fixture()
        (self.root / "normal.txt").write_bytes(b"Fixture data\n")
        new = self.commit("invalid")
        self.env["PYTHONIOENCODING"] = "cp1252"
        records = f"{REF} {new} {REF} {old}\n".encode("ascii")
        self.hook("origin", OWN, records, reason="El asunto debe comenzar con mayúscula")

    def test_invalid_ranges_refspecs_and_empty_input(self):
        old, new = self.fixture()
        valid = f"{REF} {new} {REF} {old}\n"
        malformed = "Malformed pre-push records"
        wrong_ref = "Ref update does not identify the authorized branch"
        wrong_tip = "Pre-push source does not identify the current branch tip"
        branch_lifecycle = "Branch deletion or creation is not authorized"
        for records, reason in (
            ("", "Pre-push input is empty"),
            ("bad protocol\n", malformed),
            (valid.rstrip("\n"), malformed),
            (valid.replace("\n", "\r\n"), malformed),
            (valid * 2, malformed),
            (f"(delete) {ZERO} {REF} {old}\n", branch_lifecycle),
            (f"{REF} {new} {REF} {ZERO}\n", branch_lifecycle),
            (f"{REF} {old} {REF} {new}\n", wrong_tip),
            (f"{REF} {new} refs/heads/main {old}\n", wrong_ref),
            (f"refs/heads/main {new} {REF} {old}\n", wrong_ref),
            (f"{REF} {'f' * 40} {REF} {old}\n", wrong_tip),
        ):
            with self.subTest(records=records):
                self.hook("origin", OWN, records.encode("ascii"), reason=reason)

    def test_rejects_non_fast_forward_with_current_local_tip(self):
        remote_tip, _ = self.fixture()
        self.git("reset", "--hard", remote_tip)
        (self.root / "local.txt").write_bytes(b"Local line\n")
        current = self.commit("Record alternative local tip")
        remote_tip = self.fixture_remote_successor(remote_tip)
        records = f"{REF} {current} {REF} {remote_tip}\n".encode("ascii")
        self.hook("origin", OWN, records, reason="merge-base")

    def fixture_remote_successor(self, base):
        self.git("switch", "--detach", base)
        (self.root / "remote.txt").write_bytes(b"Remote line\n")
        remote_tip = self.commit("Record alternative remote tip")
        self.git("switch", BRANCH)
        return remote_tip

    def test_reject_restricted_path_whitespace_and_gate(self):
        _, old = self.fixture()
        for name, content, title, reason in (
            ("private.zip", "fixture\n", "Add fixture file", "Restricted publication paths"),
            ("tracked.txt", "trailing  \n", "Add fixture file", "trailing whitespace"),
            ("normal.txt", "fixture\n", "invalid", "El asunto debe comenzar con mayúscula"),
        ):
            with self.subTest(name=name):
                self.git("reset", "--hard", old)
                (self.root / name).write_bytes(content.encode("ascii"))
                new = self.commit(title)
                self.hook("origin", OWN, f"{REF} {new} {REF} {old}\n".encode("ascii"),
                          reason=reason)

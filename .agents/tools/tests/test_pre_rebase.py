"""Ejecuta rebase real en repositorios sintéticos sin remoto."""

import os
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
import unittest


TOOLS = Path(__file__).resolve().parents[1]
ROOT = TOOLS.parents[1]


class PreRebaseTest(unittest.TestCase):
    def setUp(self):
        folder = TemporaryDirectory(prefix="xpr-rebase-test-")
        self.addCleanup(folder.cleanup)
        self.repo = Path(folder.name)
        self.env = {key: value for key, value in os.environ.items()
                    if not key.startswith("GIT_")}
        self.env.update(GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull)
        self.git("init", "-q", "-b", "main")
        self.git("config", "user.name", "Synthetic test")
        self.git("config", "user.email", "fixture@example.invalid")
        self.git("config", "core.hooksPath", ".githooks")
        self.git("remote", "add", "origin",
                 "https://github.com/jcg-admin/XpertvPortRoku.git")
        shutil.copy2(ROOT / ".gitattributes", self.repo / ".gitattributes")
        (self.repo / ".githooks").mkdir()
        (self.repo / ".agents/tools").mkdir(parents=True)
        for relative in (".githooks/pre-rebase", ".agents/tools/pre_rebase.py",
                         ".agents/tools/integrate_bundles_publish.py", ".agents/tools/publication.py"):
            if (ROOT / relative).exists():
                shutil.copy2(ROOT / relative, self.repo / relative)
        self.base = self.commit("base")
        self.git("switch", "-qc", "xpr-coord-operational-milestone")
        self.published = self.commit("published")
        self.tracking = "refs/remotes/origin/xpr-coord-operational-milestone"
        self.git("update-ref", self.tracking, self.published)
        self.git("switch", "-qc", "private")
        self.private = self.commit("private")

    def git(self, *args, check=True):
        return subprocess.run(["git", *args], cwd=self.repo, env=self.env,
                              capture_output=True, text=True, timeout=12, check=check)

    def commit(self, label):
        (self.repo / label).write_text(label + "\n")
        self.git("add", label)
        self.git("commit", "-qm", label)
        return self.git("rev-parse", "HEAD").stdout.strip()

    def assert_blocked(self, *args):
        before = self.git("show-ref").stdout
        result = self.git("rebase", *args, check=False)
        self.assertNotEqual(result.returncode, 0, (args, result.stdout, result.stderr))
        self.assertIn("XPR pre-rebase:", result.stderr)
        self.assertEqual(self.git("show-ref").stdout, before)

    def test_private_rebase_is_allowed(self):
        self.git("rebase", "--force-rebase", self.published)
        self.assertEqual(self.git("rev-parse", "HEAD^").stdout.strip(), self.published)

    def test_implicit_published_commit_on_private_branch_is_blocked(self):
        self.assert_blocked("--force-rebase", self.base)

    def test_explicit_published_commit_on_private_branch_is_blocked(self):
        self.git("switch", "-q", "main")
        self.assert_blocked("--force-rebase", self.base, "private")

    def test_main_is_protected_even_with_no_published_commit(self):
        self.git("switch", "-q", "main")
        self.commit("local-main-change")
        self.assert_blocked("--force-rebase", self.base)

    def test_operational_branch_is_protected_by_name(self):
        self.git("switch", "-q", "xpr-coord-operational-milestone")
        self.commit("local-operational-change")
        self.assert_blocked("--force-rebase", self.published)

    def test_missing_tracking_anchor_fails_closed(self):
        self.git("update-ref", "-d", self.tracking)
        self.assert_blocked("--force-rebase", self.published)

    def test_changed_remote_authority_fails_closed(self):
        self.git("remote", "set-url", "origin", "https://example.invalid/elsewhere")
        self.assert_blocked("--force-rebase", self.published)

    def test_other_origin_branch_also_protects_published_ancestry(self):
        self.git("update-ref", "refs/remotes/origin/release", self.private)
        self.assert_blocked("--force-rebase", self.published)

    def test_update_refs_cannot_move_a_protected_local_tip(self):
        self.git("update-ref", "refs/heads/main", self.private)
        self.git("switch", "-qc", "destination", self.published)
        destination = self.commit("new-base")
        self.git("switch", "-q", "private")
        self.assert_blocked("--update-refs", "--onto", destination, self.published)

    def test_root_rewrite_is_blocked(self):
        self.assert_blocked("--root", "--force-rebase")


if __name__ == "__main__":
    unittest.main()

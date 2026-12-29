"""Verifica el formato de integración alojada y el árbol reproducible."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import git_gate as gate


MESSAGE = "Merge pull request #9 from jcg-admin/fix/standalone-archive-guard\n\nMerge verified changes\n"
HOSTED_COMMITTER = "GitHub <noreply@github.com>"
FIRST = "a" * 40
SECOND = "b" * 40
TREE = "c" * 40
HEAD = "d" * 40


class HostedMergeTest(unittest.TestCase):
    def check(self, git, author=gate.COMMITTER, committer=HOSTED_COMMITTER,
              message=MESSAGE):
        with patch.object(gate, "git", side_effect=git):
            return gate.is_hosted_merge(HEAD, author, committer, message)

    def test_accepts_only_exact_automatic_merge_tree(self):
        self.assertTrue(self.check([f"{FIRST} {SECOND}\0{TREE}\n", TREE + "\n"]))
        self.assertFalse(self.check([f"{FIRST} {SECOND}\0{TREE}\n", HEAD + "\n"]))

    def test_rejects_wrong_identity_or_message(self):
        for author, committer, message in (
            ("Other", HOSTED_COMMITTER, MESSAGE),
            (gate.COMMITTER, "Other", MESSAGE),
            (gate.COMMITTER, HOSTED_COMMITTER, "Merge arbitrary changes"),
            (gate.COMMITTER, HOSTED_COMMITTER, MESSAGE.replace("jcg-admin/", "other/")),
        ):
            with self.subTest(author=author, committer=committer, message=message):
                self.assertFalse(self.check([], author, committer, message))

    def test_rejects_single_parent_octopus_and_conflicts(self):
        for parents in (FIRST, f"{FIRST} {SECOND} {HEAD}"):
            self.assertFalse(self.check([f"{parents}\0{TREE}\n"]))
        self.assertFalse(self.check([
            f"{FIRST} {SECOND}\0{TREE}\n",
            subprocess.CalledProcessError(1, ["git", "merge-tree"]),
        ]))

    def test_local_hook_remains_strict(self):
        self.assertTrue(list(gate.check(gate.COMMITTER, HOSTED_COMMITTER, MESSAGE)))

    def test_range_cli_accepts_hosted_tree_and_rejects_altered_tree(self):
        record = "\0".join([gate.COMMITTER, HOSTED_COMMITTER, MESSAGE])
        for tree, status in ((TREE, 0), (HEAD, 1)):
            with self.subTest(tree=tree), \
                    patch("sys.argv", ["gate", HEAD]), \
                    patch.object(gate, "git", side_effect=[
                        HEAD, record, f"{FIRST} {SECOND}\0{TREE}\n", tree + "\n"
                    ]):
                self.assertEqual(gate.main(), status)

    def test_real_git_merge_and_changed_tree(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)

            def git(*args, env=None):
                return subprocess.check_output(["git", *args], cwd=root,
                                               env=env, encoding="utf-8")

            git("init", "-q", "-b", "develop")
            git("config", "user.name", "Fixture")
            git("config", "user.email", "fixture@example.invalid")
            (root / "base").write_text("base\n", encoding="utf-8")
            git("add", ".")
            git("commit", "-qm", "Base")
            git("switch", "-qc", "fix/topic")
            (root / "topic").write_text("topic\n", encoding="utf-8")
            git("add", ".")
            git("commit", "-qm", "Topic")
            topic = git("rev-parse", "HEAD").strip()
            git("switch", "-q", "develop")
            (root / "target").write_text("target\n", encoding="utf-8")
            git("add", ".")
            git("commit", "-qm", "Target")
            target = git("rev-parse", "HEAD").strip()
            env = dict(os.environ, GIT_AUTHOR_NAME="jcg-admin",
                       GIT_AUTHOR_EMAIL="169318663+jcg-admin@users.noreply.github.com",
                       GIT_COMMITTER_NAME="GitHub",
                       GIT_COMMITTER_EMAIL="noreply@github.com")
            git("merge", "--no-ff", "-m", MESSAGE, topic, env=env)
            head = git("rev-parse", "HEAD").strip()
            (root / "unexpected").write_text("extra\n", encoding="utf-8")
            git("add", ".")
            altered_tree = git("write-tree").strip()
            altered_commit = git("commit-tree", altered_tree, "-p", target,
                                 "-p", topic, "-m", MESSAGE, env=env).strip()
            with patch.object(gate, "git", side_effect=git):
                self.assertTrue(gate.is_hosted_merge(
                    head, gate.COMMITTER, HOSTED_COMMITTER, MESSAGE))
                self.assertFalse(gate.is_hosted_merge(
                    altered_commit, gate.COMMITTER, HOSTED_COMMITTER, MESSAGE))


if __name__ == "__main__":
    unittest.main()

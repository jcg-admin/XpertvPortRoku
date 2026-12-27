"""Comprueba el orden y los límites de publicación con Git simulado."""

from pathlib import Path
import subprocess
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import integrate_bundles_publish as target


class BundlePublicationTest(unittest.TestCase):
    ROOT = Path.cwd()
    BRANCH = "xpr-coord-operational-milestone"
    REF = "refs/heads/" + BRANCH
    HEAD = "1" * 40
    BASE = "2" * 40

    def setUp(self):
        self.commands = []
        self.branch = self.BRANCH
        self.dirty = False
        self.remote_head = self.BASE
        self.after_push = self.HEAD
        self.rejected = False

    def runner(self, args, **options):
        words = list(map(str, args))
        self.commands.append(words)
        if words[0] != "git":
            return subprocess.CompletedProcess(words, 0, "")
        if "branch" in words:
            output = self.branch + "\n"
        elif "status" in words:
            output = " M changed\n" if self.dirty else ""
        elif "rev-parse" in words:
            output = self.HEAD + "\n"
        elif "ls-remote" in words:
            output = self.remote_head + "\t" + self.REF + "\n"
        elif "push" in words:
            if self.rejected:
                raise subprocess.CalledProcessError(1, words, stderr="authentication rejected")
            self.remote_head = self.after_push
            output = ""
        else:
            output = ""
        return subprocess.CompletedProcess(words, 0, output)

    def publish(self):
        with patch.object(target.subprocess, "run", side_effect=self.runner):
            return target.publish(self.ROOT)

    def test_controls_precede_explicit_non_force_push(self):
        report = self.publish()
        self.assertEqual(report["status"], "published")
        self.assertEqual(report["remote_after"], self.HEAD)
        push, = [i for i, row in enumerate(self.commands) if "push" in row]
        check, = [i for i, row in enumerate(self.commands) if "publication.py" in " ".join(row)]
        fsck, = [i for i, row in enumerate(self.commands) if "fsck" in row]
        self.assertLess(check, push)
        self.assertLess(fsck, push)
        command = self.commands[push]
        self.assertEqual(command[-2:], ["origin", self.HEAD + ":" + self.REF])
        self.assertFalse(any(word.startswith("+") or "force" in word for word in command))

    def test_locally_rejects_dirty_or_other_branch_before_network(self):
        for branch, dirty in (("main", False), (self.BRANCH, True)):
            self.branch, self.dirty = branch, dirty
            self.commands.clear()
            with self.assertRaisesRegex(ValueError, "branch|working tree"):
                self.publish()
            self.assertFalse(any({"push", "ls-remote", "fetch"} & set(row) for row in self.commands))

    def test_no_push_when_remote_already_matches(self):
        self.remote_head = self.HEAD
        self.assertEqual(self.publish()["status"], "already_current")
        self.assertFalse(any("push" in row for row in self.commands))

    def test_authentication_failure_does_not_try_to_rewrite_or_retry(self):
        self.rejected = True
        with self.assertRaises(subprocess.CalledProcessError):
            self.publish()
        self.assertEqual(sum("push" in row for row in self.commands), 1)
        self.assertFalse(any({"reset", "rebase", "checkout", "clean"} & set(row) for row in self.commands))

    def test_remote_mismatch_after_push_is_not_reported_as_published(self):
        self.after_push = "3" * 40
        with self.assertRaisesRegex(ValueError, "Remote HEAD"):
            self.publish()

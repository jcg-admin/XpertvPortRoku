"""Comprueba el orden de publicación sin operaciones remotas reales."""

import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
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

    def test_real_git_rejects_trailing_whitespace_before_push(self):
        with TemporaryDirectory(prefix="xpr-publication-") as directory:
            root = Path(directory)
            repo = root / "repo"
            repo.mkdir()
            home = root / "home"
            home.mkdir()
            env = {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
            env.update(HOME=str(home), USERPROFILE=str(home), XDG_CONFIG_HOME=str(home),
                       GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=str(home / ".gitconfig"),
                       LC_ALL="C", LANG="C")
            real_run = subprocess.run

            def local_git(*arguments):
                return real_run(
                    ["git", *arguments], cwd=repo, env=env, check=True,
                    capture_output=True, text=True, timeout=15,
                ).stdout.strip()

            local_git("init", "-q", "-b", self.BRANCH)
            for name, value in (("user.name", "Fixture"), ("user.email", "fixture@example.invalid"),
                                ("core.autocrlf", "false"), ("core.whitespace", "blank-at-eol")):
                local_git("config", "--local", name, value)
            evidence = repo / "trace.log"
            evidence.write_bytes(b"baseline\n")
            local_git("add", "--", evidence.name)
            local_git("commit", "-qm", "Start publication fixture")
            base = local_git("rev-parse", "HEAD")
            evidence.write_bytes(b"baseline\nadded evidence" + b" " + b"\n")
            local_git("add", "--", evidence.name)
            local_git("commit", "-qm", "Add evidence with trailing whitespace")
            head = local_git("rev-parse", "HEAD")
            self.assertEqual(local_git("status", "--porcelain=v1"), "")

            def simulated_transport(args, **options):
                words = list(map(str, args))
                self.commands.append(words)
                if words[0] != "git":
                    self.assertIn("publication.py", " ".join(words))
                    return subprocess.CompletedProcess(words, 0, "")
                if "ls-remote" in words:
                    return subprocess.CompletedProcess(words, 0, base + "\t" + self.REF + "\n")
                if "fetch" in words:
                    return subprocess.CompletedProcess(words, 0, "")
                self.assertIn(words[1], {"branch", "status", "rev-parse", "merge-base", "diff"})
                sanitized = dict(options, env=env, timeout=15)
                return real_run(words, **sanitized)

            with patch.object(target.subprocess, "run", side_effect=simulated_transport):
                with self.assertRaises(subprocess.CalledProcessError) as blocked:
                    target.publish(repo)
            self.assertEqual(blocked.exception.cmd, ["git", "diff", "--check", base + ".." + head])
            self.assertIn("trace.log:2", blocked.exception.stdout)
            self.assertIn("trailing whitespace", blocked.exception.stdout)
            self.assertFalse(any("push" in command for command in self.commands))
            self.assertEqual(local_git("rev-parse", "HEAD"), head)
            self.assertEqual(local_git("status", "--porcelain=v1"), "")

    def test_remote_mismatch_after_push_is_not_reported_as_published(self):
        self.after_push = "3" * 40
        with self.assertRaisesRegex(ValueError, "Remote HEAD"):
            self.publish()

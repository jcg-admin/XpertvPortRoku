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

    def test_raw_git_error_remains_a_serializable_publication_failure(self):
        def fail_tree(args, **options):
            if "ls-tree" in args:
                self.assertFalse(options["text"])
                self.assertNotIn("encoding", options)
                self.assertNotIn("errors", options)
                raise subprocess.CalledProcessError(128, args, stderr=b"missing tree: \xff\n")
            return self.runner(args, **options)

        with patch.object(target.subprocess, "run", side_effect=fail_tree):
            with self.assertRaisesRegex(ValueError, r"Git ls-tree failed: missing tree"):
                target.publish(self.ROOT)
        self.assertFalse(any("push" in row for row in self.commands))

    def test_remote_mismatch_after_push_is_not_reported_as_published(self):
        self.after_push = "3" * 40
        with self.assertRaisesRegex(ValueError, "Remote HEAD"):
            self.publish()


class PublicationRetirementTest(unittest.TestCase):
    LEGACY = (
        "XuperTV-Instalador.exe", "XuperTV-Puente-PC.exe",
        "XuperTV-v3-fixed.zip", "XuperTV-vManguangua-fixed.zip",
    )

    def setUp(self):
        temp = TemporaryDirectory(prefix="xpr-retirement ")
        self.addCleanup(temp.cleanup)
        self.repo = Path(temp.name).resolve()
        self.env = {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
        self.env.update(GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1")
        self.git("init", "-q", "-b", target.AUTHORIZED_BRANCH)
        self.git("config", "--local", "user.name", "Fixture")
        self.git("config", "--local", "user.email", "fixture@example.invalid")
        self.git("config", "--local", "core.autocrlf", "false")
        self.write("README.md", b"fixture\n")
        self.prior = self.commit("Start retirement fixture")
        for name in (*self.LEGACY, "unrelated.zip", "build/BLD07/config.txt",
                     "reference-custody/fixture.txt", "tools/publicar_ota.py"):
            self.write(name, name.encode())
        self.base = self.commit("Record the published fixture")

    def git(self, *args, raw=False):
        result = subprocess.check_output(
            ["git", "-C", str(self.repo), *args], text=not raw, env=self.env,
            stderr=subprocess.PIPE, timeout=15,
        )
        return result if raw else result.strip()

    def write(self, name, data):
        path = self.repo / name
        path.parent.mkdir(exist_ok=True, parents=True)
        path.write_bytes(data)

    def commit(self, subject):
        self.git("add", "-A")
        self.git("commit", "-qm", subject, "-m", "Retain explicit regression scope.")
        return self.git("rev-parse", "HEAD")

    def check(self, head):
        target.check_publication_paths(self.git, self.base, head)

    def test_allows_exact_four_preexisting_root_deletions(self):
        for name in self.LEGACY:
            (self.repo / name).unlink()
        head = self.commit("Retire published distributables")
        self.check(head)
        self.assertEqual(self.git("rev-parse", "HEAD"), head)
        self.assertEqual(self.git("status", "--porcelain"), "")

    def test_rejects_modified_or_reintroduced_root_artifact(self):
        name = self.LEGACY[0]
        for data in (b"changed", None, name.encode(), None):
            if data is None:
                (self.repo / name).unlink()
            else:
                self.write(name, data)
            head = self.commit("Change the published fixture")
        with self.assertRaisesRegex(ValueError, r"(?s)XuperTV-Instalador\.exe.*\bA\b|\bA\b.*XuperTV-Instalador\.exe"):
            self.check(head)

    def test_rejects_retirement_when_path_still_present(self):
        name = self.LEGACY[1]
        (self.repo / name).unlink()
        self.commit("Temporarily remove a distributable")
        self.write(name, name.encode())
        head = self.commit("Restore a published distributable")
        with self.assertRaisesRegex(ValueError, r"XuperTV-Puente-PC\.exe"):
            self.check(head)

    def test_rejects_unauthorized_relocation_with_unrestricted_suffix(self):
        name = self.LEGACY[2]
        folder = self.repo / "other"
        folder.mkdir()
        (self.repo / name).rename(folder / "disguised.dat")
        head = self.commit("Relocate a published distributable")
        with self.assertRaisesRegex(ValueError, r"other/disguised\.dat"):
            self.check(head)

    def test_rejects_copy_then_delete_across_pending_commits(self):
        name = self.LEGACY[2]
        self.write("other/copy.dat", (self.repo / name).read_bytes())
        self.commit("Copy a published distributable")
        (self.repo / name).unlink()
        head = self.commit("Remove the original root file")
        with self.assertRaisesRegex(ValueError, r"other/copy\.dat"):
            self.check(head)

    def test_rejects_replacing_exact_artifact_with_directory(self):
        name = self.LEGACY[0]
        (self.repo / name).unlink()
        self.write(name + "/note.txt", b"not a retired path")
        head = self.commit("Replace a root artifact with a directory")
        with self.assertRaisesRegex(ValueError, r"XuperTV-Instalador\.exe"):
            self.check(head)

    def test_rejects_addition_and_deletion_outside_exact_exemption(self):
        self.write("sub/" + self.LEGACY[3], b"not the root artifact")
        (self.repo / "unrelated.zip").unlink()
        head = self.commit("Change other restricted outputs")
        with self.assertRaisesRegex(ValueError, r"(?s)sub/XuperTV-vManguangua-fixed\.zip.*unrelated\.zip"):
            self.check(head)

    def test_preserves_protected_path_policy(self):
        for name in ("build/BLD07/config.txt", "reference-custody/fixture.txt", "tools/publicar_ota.py"):
            (self.repo / name).unlink()
        head = self.commit("Remove protected reference fixtures")
        with self.assertRaisesRegex(ValueError, r"(?s)BLD07/config.txt.*reference-custody/fixture.txt.*publicar_ota.py"):
            self.check(head)

    def test_checks_every_merge_parent_including_non_first_parent(self):
        tree = self.git("rev-parse", self.base + "^{tree}")
        head = self.git("commit-tree", tree, "-p", self.base, "-p", self.prior,
                        "-m", "Join an already published ancestor",
                        "-m", "The second parent does not have restricted paths.")
        with self.assertRaisesRegex(ValueError, rf"(?s)unrelated\.zip.*parent={self.prior}|parent={self.prior}.*unrelated\.zip"):
            self.check(head)

    def test_raw_path_with_newline_is_preserved(self):
        name = b"restricted\nname.exe"
        raw = b":000000 100644 " + b"0" * 40 + b" " + b"a" * 40 + b" A\0" + name + b"\0"

        def git(*args, raw=False):
            self.assertTrue(raw)
            return mocked_output

        mocked_output = raw
        change, = target.publication_changes(git, self.base, self.prior)
        self.assertEqual(change[0], os.fsdecode(name))
        mocked_output = raw[:-1]
        with self.assertRaisesRegex(ValueError, "Malformed NUL-delimited"):
            list(target.publication_changes(git, self.base, self.prior))

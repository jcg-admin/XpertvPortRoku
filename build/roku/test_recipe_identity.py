"""Comprueba identidades de insumos de receta con sólo objetos Git sintéticos."""

from hashlib import sha256
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

import recipe_identity as target


@unittest.skipUnless(shutil.which("git"), "Requires local Git")
class RecipeIdentityTest(unittest.TestCase):
    def setUp(self):
        fixture = TemporaryDirectory(prefix="recipe identity ")
        self.addCleanup(fixture.cleanup)
        self.repo = Path(fixture.name)
        runner = patch.object(target, "git", self.git)
        runner.start()
        self.addCleanup(runner.stop)
        self.git("init", "-q")
        self.write("tools/launch.sh", b'echo "fixture"\n')
        self.write("tools/runtime.py", b"# Fixture runtime\n")
        self.write("policy.json", b'{"decision":null}\n')
        self.write(target.MUTABLE_AUTHORITY, b'{"decision":null}\n')
        self.commit("Record fixture code")
        self.first = self.head()

    def write(self, name, content):
        destination = self.repo / name
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.write_bytes(content)

    def git(self, *args):
        return subprocess.check_output(
            ["git", "-c", "user.name=Fixture", "-c", "user.email=fixture@example.invalid",
             "-c", "core.hooksPath=.git/hooks", "-c", "core.autocrlf=false", *args], cwd=self.repo, timeout=15,
        )

    def commit(self, subject):
        self.git("add", ".")
        self.git("commit", "-qm", subject)

    def head(self):
        return self.git("rev-parse", "HEAD").decode().strip()

    def closure(self, revision, paths, **options):
        return target.git_recipe_files(revision, paths, excluded=("policy.json",), **options)

    def test_identity_depends_on_declared_tree_not_policy_or_commit_metadata(self):
        paths = ("tools/runtime.py", "tools/launch.sh")
        expected = self.closure(self.first, paths)
        self.write("policy.json", b'{"decision":"fixture approval"}\n')
        self.commit("Change only synthetic authority")
        self.assertEqual(self.closure(self.head(), tuple(reversed(paths))), expected)
        self.assertEqual(list(expected), sorted(paths))
        self.assertEqual(expected["tools/launch.sh"],
                         {"mode": "100644", "bytes": 15, "sha256": sha256(b'echo "fixture"\n').hexdigest()})
        with self.assertRaisesRegex(ValueError, "excluded"):
            self.closure(self.head(), (*paths, "policy.json"))
        with self.assertRaisesRegex(ValueError, "excluded"):
            target.git_recipe_files(self.head(), (*paths, target.MUTABLE_AUTHORITY))

    def test_checkout_comparison_accepts_only_line_ending_materialization(self):
        files = ("tools/launch.sh",)
        self.write(files[0], b'echo "fixture"\r\n')
        self.assertEqual(self.closure(self.first, files, checkout=self.repo), self.closure(self.first, files))
        self.write(files[0], b'echo "different"\r\n')
        with self.assertRaisesRegex(ValueError, "differs"):
            self.closure(self.first, files, checkout=self.repo)

    def test_rejects_relative_ref_non_regular_and_ambiguous_paths(self):
        self.git("tag", "-a", "fixture", "-m", "Fixture tag")
        tagged = self.git("rev-parse", "fixture").decode().strip()
        self.git("update-index", "--add", "--cacheinfo",
                 "120000," + self.git("rev-parse", self.first + ":tools/launch.sh").decode().strip() + ",link")
        self.git("commit", "-qm", "Add tracked symlink mode")
        for revision, paths in (("HEAD", ("tools/launch.sh",)), (tagged, ("tools/launch.sh",)),
                                (self.head(), ("link",)),
                                (self.first, ("tools/launch.sh", "Tools/launch.sh")),
                                (self.first, ("tools/../policy.json",)), (self.first, ("tools/no-file",))):
            with self.subTest(revision=revision, paths=paths), self.assertRaises(ValueError):
                self.closure(revision, paths)

    def test_legacy_git_blob_still_requires_non_executable_regular_mode(self):
        self.git("update-index", "--chmod=+x", "tools/launch.sh")
        self.git("commit", "-qm", "Mark fixture launcher executable")
        with self.assertRaises(ValueError):
            target.regular_git_blob(self.head(), "tools/launch.sh")
        mode = self.closure(self.head(), ("tools/launch.sh",))["tools/launch.sh"]["mode"]
        self.assertEqual(mode, "100755")

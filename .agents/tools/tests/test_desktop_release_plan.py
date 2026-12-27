"""Comprueba la receta sin emitir EXE, restaurar ni invocar MSBuild."""

import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest


ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "build/desktop"))
import crossbuild


class DesktopReleasePlanTest(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name).resolve()
        self.env = dict(os.environ, GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull)
        for part, stem in (("bridge", "Bridge"), ("installer", "Installer")):
            for suffix in ("cs", "csproj"):
                relative = Path("xupertv-desktop") / part / f"XuperTv{stem}.{suffix}"
                target = self.root / relative
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_bytes((ROOT / relative).read_bytes())
        self.git("init", "-q")
        self.git("config", "--local", "core.autocrlf", "false")
        self.git("add", "--all")
        self.git("-c", "user.name=Fixture", "-c", "user.email=fixture@example.invalid",
                 "-c", "core.hooksPath=.disabled-test-hooks", "commit", "-qm", "Record sources")
        self.head = self.git("rev-parse", "HEAD")

    def git(self, *args):
        return subprocess.check_output(["git", *args], cwd=self.root, env=self.env, text=True).strip()

    def test_recipe_is_revision_bound_and_cannot_execute(self):
        before = self.git("status", "--porcelain")
        plan = crossbuild.release_plan(self.root, self.head, "2.0.57")
        self.assertEqual(plan["git_revision"], self.head)
        self.assertEqual(plan["execution"], "NOT_AUTHORIZED")
        self.assertFalse(plan["built"])
        self.assertEqual(plan["outputs"], {
            "bridge": "XuperTV-Bridge-2.0.57.exe", "installer": "XuperTV-Installer-2.0.57.exe",
        })
        self.assertFalse(any("XprChannelPackage" in flag for flag in plan["bridge"]["msbuild_arguments"]))
        self.assertIn("-p:XprChannelPackage=<authorized-roku-zip>", plan["installer"]["msbuild_arguments"])
        self.assertIn("-p:XprChannelPackageSha256=<authorized-roku-sha256>",
                      plan["installer"]["msbuild_arguments"])
        self.assertNotIn("-p:XprDesktopBuildAuthorized=true", str(plan))
        self.assertEqual(self.git("status", "--porcelain"), before)
        self.assertFalse((self.root / "dist").exists())

    def test_rejects_dirty_worktree_and_unrelated_revision(self):
        with self.assertRaisesRegex(ValueError, "revision"):
            crossbuild.release_plan(self.root, "a" * 40, "2.0.57")
        (self.root / "xupertv-desktop/bridge/XuperTvBridge.cs").write_text("different")
        with self.assertRaisesRegex(ValueError, "clean"):
            crossbuild.release_plan(self.root, self.head, "2.0.57")

    def test_rejects_unsafe_or_invalid_assembly_versions(self):
        for version in ("../2.0.57", "2.0", "2.0.65535", "2.0.57;flag"):
            with self.subTest(version=version), self.assertRaisesRegex(ValueError, "version"):
                crossbuild.release_plan(self.root, self.head, version)

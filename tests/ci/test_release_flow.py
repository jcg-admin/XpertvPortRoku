"""Prueba preparación y plan sin paquete, etiquetas ni GitHub."""

import json
import os
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
import unittest

ROOT = Path(__file__).resolve().parents[2]
MANIFESTS = ("xupertv-app/src/manifest", "xupertv-lib/src/manifest")


@unittest.skipUnless(shutil.which("git") and shutil.which("sh"), "Requires Git and sh")
class ReleaseFlowTest(unittest.TestCase):
    def setUp(self):
        temporary = TemporaryDirectory(prefix="release flow ")
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        self.git("init", "-q")
        self.git("config", "user.name", "Fixture User")
        self.git("config", "user.email", "fixture@example.test")
        self.git("config", "core.autocrlf", "false")
        for source in ("build/ci/release.sh", "build/ci/release_plan.py",
                       "build/ci/python_path.sh"):
            dest = self.root / source
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / source, dest)
        for path in MANIFESTS:
            manifest = self.root / path
            manifest.parent.mkdir(parents=True, exist_ok=True)
            manifest.write_bytes(b"title=Fixture\r\nmajor_version=2\r\n"
                                 b"minor_version=0\r\nbuild_version=57\r\n")
        (self.root / "CHANGELOG.rst").write_bytes(
            b"Changes\n=======\n\nUnreleased\n----------\n\n* Fixture\n")
        self.git("add", ".")
        self.git("commit", "-qm", "Fixture")
        self.head = self.git("rev-parse", "HEAD")

    def git(self, *args):
        return subprocess.check_output(["git", *args], cwd=self.root, text=True).strip()

    def run_release(self, *args):
        return subprocess.run(
            ["sh", "build/ci/release.sh", *args], cwd=self.root,
            text=True, capture_output=True, timeout=20,
        )

    def test_canary_and_stable_plans_do_not_create_refs_or_files(self):
        for lane in ("canary", "stable"):
            result = self.run_release("plan", lane, self.head, "2.0.57")
            self.assertEqual(result.returncode, 0, result.stderr)
            report = json.loads(result.stdout)
            self.assertEqual(report["revision"], self.head)
            self.assertEqual(report["version"], "2.0.57")
            self.assertEqual(report["publication"], "NOT_AUTHORIZED")
            self.assertFalse(report["tag_created"])
            self.assertEqual(report["product_build"], "NOT_RUN")
        self.assertEqual(self.git("tag", "--list"), "")
        self.assertEqual(self.git("status", "--porcelain"), "")

    def test_rejects_mismatch_existing_tag_and_dirty_checkout(self):
        self.assertNotEqual(self.run_release("plan", "stable", self.head, "2.0.58").returncode, 0)
        self.git("commit", "--allow-empty", "-qm", "Later")
        later = self.git("rev-parse", "HEAD")
        self.git("tag", "v2.0.57", self.head)
        self.assertNotEqual(self.run_release("plan", "stable", later).returncode, 0)
        (self.root / "unknown").touch()
        self.assertNotEqual(self.run_release("plan", "canary", later).returncode, 0)

    def test_prepare_updates_exact_pair_and_notes_without_commit(self):
        self.git("switch", "-qc", "release/2.0.58")
        result = self.run_release("prepare", "2.0.58")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.git("rev-parse", "HEAD"), self.head)
        self.assertEqual(set(self.git("diff", "--name-only").splitlines()),
                         {*MANIFESTS, "CHANGELOG.rst"})
        for path in MANIFESTS:
            self.assertEqual((self.root / path).read_bytes(),
                             b"title=Fixture\r\nmajor_version=2\r\n"
                             b"minor_version=0\r\nbuild_version=58\r\n")
        self.assertIn(b"2.0.58\n------\n\n* Fixture", (self.root / "CHANGELOG.rst").read_bytes())
        self.assertEqual(self.git("tag", "--list"), "")

    def test_prepare_rejects_wrong_branch_and_nonincrement(self):
        self.assertNotEqual(self.run_release("prepare", "2.0.58").returncode, 0)
        self.git("switch", "-qc", "release/2.0.57")
        self.assertNotEqual(self.run_release("prepare", "2.0.57").returncode, 0)
        self.assertEqual(self.git("status", "--porcelain"), "")

    def test_plan_rejects_inconsistent_manifest_versions(self):
        manifest = self.root / MANIFESTS[1]
        manifest.write_bytes(manifest.read_bytes().replace(b"=57", b"=58"))
        self.git("add", MANIFESTS[1])
        self.git("commit", "-qm", "Change library only")
        result = self.run_release("plan", "canary", self.git("rev-parse", "HEAD"))
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("versions differ", result.stderr)

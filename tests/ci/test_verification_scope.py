"""Comprueba selección de CI usando objetos Git reales."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "build/ci"))
import verification_scope as scope


class VerificationScopeTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.git("init", "-q")
        self.git("config", "user.name", "Fixture")
        self.git("config", "user.email", "fixture@example.invalid")
        self.write("doc/engineering/ci-cd.rst", b"Title\n=====\n")
        self.base = self.commit()

    def git(self, *args):
        return subprocess.check_output(["git", *args], cwd=self.root, text=True).strip()

    def write(self, name, data):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)

    def commit(self):
        self.git("add", ".")
        self.git("commit", "-qm", "Record fixture")
        return self.git("rev-parse", "HEAD")

    def profile(self, head, target="develop", review=False, check=False):
        return scope.select(self.root, self.base, head, target, review, check)

    def test_documentation_only_and_permanent_targets(self):
        self.write("doc/engineering/ci-cd.rst", b"Title\n=====\n\nNew.\n")
        head = self.commit()
        self.assertEqual(self.profile(head, check=True), "documentation")
        for target in ("test", "main", "xpr-coord-operational-milestone"):
            self.assertEqual(self.profile(head, target), "full")

    def test_any_source_or_machine_readable_change_requires_full(self):
        for path in ("xupertv-lib/src/source/Main.brs", "build/ci/verify.sh",
                     "doc/project-management/planning/backlog/example.json",
                     ".github/workflows/verify.yml",
                     "doc/references/example.pdf"):
            self.write(path, b"fixture")
            self.assertEqual(self.profile(self.commit()), "full")

    def test_addition_is_documentation_but_deletion_is_full(self):
        self.write("doc/quality/evidence.rst", b"Evidence\n========\n")
        self.assertEqual(self.profile(self.commit()), "documentation")
        (self.root / "doc/engineering/ci-cd.rst").unlink()
        self.assertEqual(self.profile(self.commit()), "full")

    def test_scope_uses_selected_checkout_despite_inherited_git_context(self):
        self.write("doc/engineering/ci-cd.rst", b"Title\n=====\n\nNew.\n")
        head = self.commit()
        with tempfile.TemporaryDirectory() as redirected:
            subprocess.run(["git", "init", "-q", redirected], check=True)
            context = {
                "GIT_DIR": str(Path(redirected) / ".git"),
                "GIT_WORK_TREE": redirected,
            }
            with patch.dict(os.environ, context):
                self.assertEqual(self.profile(head, check=True), "documentation")

    def test_mode_change_requires_full(self):
        self.git("update-index", "--chmod=+x", "doc/engineering/ci-cd.rst")
        self.git("commit", "-qm", "Change executable mode")
        self.assertEqual(self.profile(self.git("rev-parse", "HEAD")), "full")

    def test_conflict_markers_and_non_utf8_rejected(self):
        for invalid in (b"<<<<<<< HEAD\n", b"\xff"):
            self.write("doc/engineering/ci-cd.rst", invalid)
            with self.assertRaises(ValueError):
                self.profile(self.commit(), check=True)

    def test_zero_base_and_no_delta_are_full(self):
        self.assertEqual(scope.select(self.root, "0"*40, self.base,
                                      "develop", False, False), "full")
        self.assertEqual(self.profile(self.base), "full")

    def test_review_uses_common_ancestor_and_checks_target_delta(self):
        self.git("switch", "-qc", "review")
        self.write("doc/quality/review.rst", b"Review\n======\n")
        review = self.commit()
        self.git("switch", "-qc", "target", self.base)
        self.write("xupertv-lib/src/source/Main.brs", b"sub Main()\nend sub\n")
        target = self.commit()
        self.assertEqual(scope.select(self.root, target, review, "develop",
                                      True, True), "documentation")
        with self.assertRaises(ValueError):
            scope.select(self.root, target, review, "develop", False, False)


if __name__ == "__main__":
    unittest.main()

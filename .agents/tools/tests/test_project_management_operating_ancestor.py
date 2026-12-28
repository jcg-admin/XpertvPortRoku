"""Distingue disponibilidad de un objeto, relación Git y error de consulta."""

from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import project_management_reconciliation as audit


class OperatingAncestorTest(unittest.TestCase):
    """Sólo una relación Git positiva acredita la ascendencia."""

    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = directory.name
        self.git("init", "-q")
        self.git("config", "user.name", "Fixture")
        self.git("config", "user.email", "fixture@example.invalid")
        self.git("commit", "--allow-empty", "--no-gpg-sign", "-qm", "Base")
        self.base = self.git("rev-parse", "HEAD")
        self.git("commit", "--allow-empty", "--no-gpg-sign", "-qm", "Successor")
        self.head = self.git("rev-parse", "HEAD")

    def git(self, *args):
        return subprocess.check_output(["git", "-C", self.root, *args], text=True).strip()

    def test_verified_ancestor(self):
        self.assertEqual(audit.operating_ancestor_status(self.root, self.base, self.head), "verified")

    def test_unavailable_anchor(self):
        self.assertEqual(audit.operating_ancestor_status(self.root, "1" * 40, self.head),
                         "required_object_unavailable")

    def test_existing_commit_on_other_line(self):
        other = self.git("commit-tree", "HEAD^{tree}", "-p", self.base, "-m", "Other")
        self.assertEqual(audit.operating_ancestor_status(self.root, other, self.head), "not_ancestor")

    def test_existing_tree_does_not_count_as_anchor(self):
        tree = self.git("rev-parse", "HEAD^{tree}")
        self.assertEqual(audit.operating_ancestor_status(self.root, tree, self.head),
                         "required_object_not_commit")

    def test_ancestry_check_failure_is_not_a_negative_proof(self):
        result = [subprocess.CompletedProcess([], 0, b"commit\n"),
                  subprocess.CompletedProcess([], 128, b"")]
        with patch.object(audit.subprocess, "run", side_effect=result) as command:
            self.assertEqual(audit.operating_ancestor_status(self.root, self.base, self.head),
                             "check_error")
        for call in command.call_args_list:
            self.assertIn("--no-replace-objects", call.args[0])
            self.assertEqual(call.kwargs["env"]["GIT_ALLOW_PROTOCOL"], "")
            self.assertEqual(call.kwargs["env"]["GIT_NO_LAZY_FETCH"], "1")

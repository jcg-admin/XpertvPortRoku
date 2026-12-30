"""Caracteriza candidatos sucesores sin otorgar una adjudicación."""

from copy import deepcopy
import hashlib
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import project_management_semantic_review as review


class SuccessorCandidateTest(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name)
        self.git("init", "-q")
        self.git("config", "user.name", "Synthetic reviewer fixture")
        self.git("config", "user.email", "fixture@example.invalid")
        self.path = "doc/example.rst"
        (self.root / "doc").mkdir()
        self.old = self.commit(b"Old\nOne\nTwo\n")
        self.new = self.commit(b"New\nOne\nThree\n")
        self.units = {
            "XPR-KU-00001": {
                "path": self.path, "source_revision": self.old,
                "first": 1, "last": 3,
                "sha256": self.digest(b"Old\nOne\nTwo\n"),
            },
        }
        self.candidate = {
            "unit": "XPR-KU-00001",
            "old": dict(
                self.units["XPR-KU-00001"],
                revision=self.old,
            ),
            "successor": {
                "path": self.path, "revision": self.new,
                "first": 1, "last": 3,
                "sha256": self.digest(b"New\nOne\nThree\n"),
            },
        }
        del self.candidate["old"]["source_revision"]

    def git(self, *args):
        return subprocess.check_output(
            ["git", "-C", str(self.root), *args],
            stderr=subprocess.DEVNULL,
        ).decode().strip()

    def commit(self, data):
        (self.root / self.path).write_bytes(data)
        self.git("add", self.path)
        self.git("commit", "-qm", "Fixture revision")
        return self.git("rev-parse", "HEAD")

    @staticmethod
    def digest(data):
        return hashlib.sha256(data).hexdigest()

    def check(self, candidates):
        return review.validate_successor_candidates(self.root, self.units, candidates)

    def test_exact_pair_leaves_historical_registry_unchanged(self):
        before = deepcopy(self.units)
        self.assertEqual(self.check([self.candidate]), ["XPR-KU-00001"])
        self.assertEqual(before, self.units)
        self.assertEqual(self.check([]), [])

    def test_rejects_wrong_old_or_successor_span(self):
        for side, field, value in (
            ("old", "sha256", "0" * 64),
            ("old", "first", 2),
            ("old", "revision", self.new),
            ("successor", "sha256", "0" * 64),
            ("successor", "last", 4),
            ("successor", "first", True),
            ("successor", "path", "doc/../example.rst"),
            ("successor", "revision", self.new[:8]),
            ("successor", "revision", "0" * 40),
        ):
            with self.subTest(side=side, field=field):
                candidate = deepcopy(self.candidate)
                candidate[side][field] = value
                with self.assertRaises(ValueError):
                    self.check([candidate])

    def test_rejects_unknown_duplicate_or_authority_claim(self):
        for candidates in (
            [dict(self.candidate, unit="XPR-KU-99999")],
            [self.candidate, deepcopy(self.candidate)],
            [dict(self.candidate, disposition="reviewed_documentary")],
        ):
            with self.assertRaises(ValueError):
                self.check(candidates)

    def test_rejects_non_descendant_even_with_exact_bytes(self):
        self.git("checkout", "-q", "--detach", self.old)
        sibling = self.commit(b"New sibling\n")
        self.git("checkout", "-q", "--detach", self.new)
        candidate = deepcopy(self.candidate)
        candidate["successor"].update(
            revision=sibling, first=1, last=1,
            sha256=self.digest(b"New sibling\n"),
        )
        with self.assertRaises(ValueError):
            self.check([candidate])

    def test_rejects_changed_or_duplicated_successor_in_current_head(self):
        self.commit(b"New\nOne\nFour\n")
        with self.assertRaises(ValueError):
            self.check([self.candidate])
        self.commit(b"New\nOne\nThree\nNew\nOne\nThree\n")
        with self.assertRaises(ValueError):
            self.check([self.candidate])

    def test_rejects_overlapping_occurrences(self):
        revision = self.commit(b"Repeated\nRepeated\n")
        candidate = deepcopy(self.candidate)
        candidate["successor"].update(
            revision=revision, last=2,
            sha256=self.digest(b"Repeated\nRepeated\n"),
        )
        self.commit(b"Repeated\nRepeated\nRepeated\n")
        with self.assertRaises(ValueError):
            self.check([candidate])

    def test_allows_unique_exact_relocation(self):
        self.commit(b"Other\nNew\nOne\nThree\n")
        self.assertEqual(self.check([self.candidate]), ["XPR-KU-00001"])

    def test_rejects_two_units_claiming_same_successor(self):
        self.units["XPR-KU-00002"] = deepcopy(self.units["XPR-KU-00001"])
        second = dict(self.candidate, unit="XPR-KU-00002")
        with self.assertRaises(ValueError):
            self.check([self.candidate, second])


if __name__ == "__main__":
    unittest.main()

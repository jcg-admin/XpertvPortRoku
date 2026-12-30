"""Caracteriza candidatos sucesores sin otorgar una adjudicación."""

from copy import deepcopy
import hashlib
import json
from pathlib import Path
import subprocess
import shutil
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

    def test_cli_validates_explicit_input_without_changing_registry(self):
        tools = self.root / ".agents/tools"
        tools.mkdir(parents=True)
        for name in (
            "planning_control.py", "project_management_reconciliation.py",
            "project_management_semantic_review.py",
        ):
            shutil.copyfile(Path(review.__file__).parent / name, tools / name)
        index = self.root / "doc/knowledge-base/index.json"
        index.parent.mkdir()
        index.write_text(json.dumps({
            "units": [dict(unit, id=key) for key, unit in self.units.items()],
        }))
        self.git("add", str(index))
        self.git("commit", "-qm", "Synthetic immutable index")
        before = index.read_bytes()
        dirty = self.git("status", "--short")

        def cli(payload):
            return subprocess.run(
                [sys.executable, "-B", str(tools / "planning_control.py"),
                 "check-successor-candidates"],
                input=payload, text=True, capture_output=True, check=False,
            )

        valid = cli(json.dumps([self.candidate]))
        self.assertEqual(valid.returncode, 0, valid.stderr)
        self.assertEqual(json.loads(valid.stdout), {
            "candidate_identity_verified": ["XPR-KU-00001"],
        })
        invalid = deepcopy(self.candidate)
        invalid["successor"]["sha256"] = "0" * 64
        for payload in ("", json.dumps([invalid]), '[{"unit":"a","unit":"b"}]'):
            result = cli(payload)
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(result.stdout, "")
        (self.root / self.path).write_bytes(b"Uncommitted change\n")
        result = cli(json.dumps([self.candidate]))
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(result.stdout, "")
        self.git("checkout", "--", self.path)
        self.assertEqual(index.read_bytes(), before)
        self.assertEqual(self.git("status", "--short"), dirty)

    def test_replacement_refs_cannot_substitute_commit_content(self):
        replacement = self.commit(b"Wrong replacement bytes\n")
        self.git("checkout", "-q", "--detach", self.new)
        self.git("replace", self.new, replacement)
        self.assertEqual(self.check([self.candidate]), ["XPR-KU-00001"])

    def test_rejects_two_units_claiming_same_successor(self):
        self.units["XPR-KU-00002"] = deepcopy(self.units["XPR-KU-00001"])
        second = dict(self.candidate, unit="XPR-KU-00002")
        with self.assertRaises(ValueError):
            self.check([self.candidate, second])


if __name__ == "__main__":
    unittest.main()

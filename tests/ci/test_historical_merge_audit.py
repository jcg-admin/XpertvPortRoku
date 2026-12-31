"""Pruebas negativas y positivas del expediente histórico, sin excepciones G01."""

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / ".agents/tools"))

from audit_historical_merge import MergeIdentity, object_identity, verify_identity


def fixture(parents=("a" * 40, "b" * 40), author="Example <example@example.org>",
            tree="c" * 40, signature=True):
    headers = ["tree " + tree, *["parent " + parent for parent in parents],
               "author " + author + " 1234567890 +0000",
               "committer GitHub <noreply@github.com> 1234567890 +0000"]
    if signature:
        headers.append("gpgsig synthetic-test-signature")
    return ("\n".join(headers) + "\n\nReviewed merge\n").encode()


class HistoricalMergeAuditTests(unittest.TestCase):
    def setUp(self):
        self.raw = fixture()
        self.expected = MergeIdentity(
            object_identity(self.raw), ("a" * 40, "b" * 40), "c" * 40,
            "Example <example@example.org>", "GitHub <noreply@github.com>",
            "Reviewed merge",
        )

    def test_exact_object_is_accepted_structurally(self):
        verify_identity(self.raw, self.expected)

    def test_modified_object_is_rejected(self):
        for raw in (fixture(tree="d" * 40), fixture(signature=False),
                    fixture(parents=("b" * 40, "a" * 40)),
                    fixture(author="Other <other@example.org>")):
            with self.subTest(raw=raw):
                with self.assertRaises(ValueError):
                    verify_identity(raw, self.expected)

    def test_rehashed_object_cannot_change_reviewed_fields(self):
        for raw in (fixture(tree="d" * 40), fixture(signature=False),
                    fixture(parents=("b" * 40, "a" * 40)),
                    fixture(author="Other <other@example.org>")):
            altered = MergeIdentity(object_identity(raw), self.expected.parents,
                                    self.expected.tree, self.expected.author,
                                    self.expected.committer, self.expected.message)
            with self.subTest(raw=raw):
                with self.assertRaises(ValueError):
                    verify_identity(raw, altered)


if __name__ == "__main__":
    unittest.main()

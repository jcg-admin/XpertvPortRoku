"""Controles de admisión para un registro que no amplía el denominador."""
import copy
import json
from pathlib import Path
import sys
import unittest
from verify_directed_desktop import build


def verify(actual, expected):
    if actual != expected:
        raise ValueError("Directed evidence does not match the frozen Git sources")


class DirectedDesktopTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.expected = build(Path(sys.argv.pop()))
        cls.actual = json.loads(Path(__file__).with_name("desktop-directed-results.json").read_text())

    def test_unchanged_evidence(self):
        verify(self.actual, self.expected)

    def test_modified_claims_rejected(self):
        for field, value in (("result", "PASS"), ("line", 1),
                             ("production_revision", self.expected["evidence_revision"]),
                             ("selection", "current"), ("native", "PASS")):
            with self.subTest(field=field):
                candidate = copy.deepcopy(self.actual)
                candidate["cases"][1][field] = value
                with self.assertRaises(ValueError):
                    verify(candidate, self.expected)

    def test_extra_and_missing_rows_rejected(self):
        for rows in (self.actual["cases"][1:], self.actual["cases"] + self.actual["cases"][:1]):
            with self.assertRaises(ValueError):
                verify(dict(self.actual, cases=rows), self.expected)


if __name__ == "__main__":
    repo = sys.argv.pop()
    # La ruta no es un selector de unittest.
    suite = unittest.defaultTestLoader.loadTestsFromTestCase(DirectedDesktopTest)
    sys.argv.append(repo)
    sys.exit(not unittest.TextTestRunner().run(suite).wasSuccessful())

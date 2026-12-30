"""Rechazo de etiquetas, poblaciones y estados de la receta dirigida."""

import json
import unittest

from lab0012_qualification import COHORTS, validate_cohort


def transcript(cohort, phase):
    rows = []
    for label in cohort.labels:
        status = "FAIL" if phase == "red" and label in cohort.failures else "PASS"
        rows.append(f"{status} {json.dumps({'label': label})}")
    rows.append(f"FAILURES= {len(cohort.failures) if phase == 'red' else 0}")
    return ("\n".join(rows) + "\n").encode()


class Lab0012Tests(unittest.TestCase):
    def test_exact_cases_and_independent_red(self):
        self.assertEqual(sum(len(c.labels) for c in COHORTS), 62)
        self.assertEqual(sum(len(c.failures) for c in COHORTS), 3)
        self.assertEqual(len({c.red for c in COHORTS if c.red}), 2)
        for cohort in COHORTS:
            validate_cohort(transcript(cohort, "green"), cohort, "green")
            if cohort.red:
                validate_cohort(transcript(cohort, "red"), cohort, "red")

    def test_reject_wrong_identity_or_population(self):
        cohort = COHORTS[0]
        raw = transcript(cohort, "green")
        for broken in (raw.replace(cohort.labels[0].encode(), b"other label"),
                       raw.replace(b"FAILURES= 0", b"FAILURES= 1"),
                       raw.replace(b"PASS", b"FAIL", 1),
                       raw.split(b"\n", 1)[1]):
            with self.assertRaises(ValueError):
                validate_cohort(broken, cohort, "green")

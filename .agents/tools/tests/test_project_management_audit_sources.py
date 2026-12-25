"""Prueba criterios originales sin inferir autoridad por texto parecido."""

from copy import deepcopy
from pathlib import Path
import unittest

import project_management_reconciliation as audit

ROOT = Path(__file__).resolve().parents[3]
PATH = "doc/project-management/planning/requirements/candidate-criteria.json"


class AuditSourceTest(unittest.TestCase):
    def test_criteria_requires_complete_population_and_exact_source(self):
        data = audit.read(ROOT, PATH)
        keys = {f"REC-{i:02d}" for i in range(1, 7)}
        self.assertEqual(set(audit.candidate_criteria(ROOT, keys, data)), keys)
        omitted, blank, ambiguous = (deepcopy(data) for _ in range(3))
        del omitted["REC-02"]
        blank["REC-01"]["text"] = " "
        ambiguous["REC-01"]["anchor"] = "a"
        for candidate in (omitted, blank, ambiguous):
            with self.assertRaises(ValueError):
                audit.candidate_criteria(ROOT, keys, candidate)

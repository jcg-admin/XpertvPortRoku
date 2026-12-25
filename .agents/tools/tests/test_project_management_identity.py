"""Pruebas adversas de identidad, clasificación y denominador de cobertura."""

import copy
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import project_management as management
import project_management_reconciliation as audit


class RequirementIdentityTest(unittest.TestCase):
    """Un requisito no hereda identidad ni tipo de una unidad o atributo."""

    @classmethod
    def setUpClass(cls):
        cls.root = management.ROOT
        cls.catalog = audit.read(cls.root, audit.CONTROL)
        cls.sheets = management.build(cls.root)["sheets"]

    def rows(self, name):
        return self.sheets[name]["rows"]

    def test_historical_aliases_are_not_reordered(self):
        rows = audit.validate_observation_aliases(self.root, self.catalog)
        self.assertEqual(rows["NFR-SOURCE:19"]["selector"], "proxy-response-and-idle")
        self.assertEqual(rows["NFR-SOURCE:21"]["selector"], "bridge-time-budget")
        broken = copy.deepcopy(self.catalog)
        a, b = broken["observations"][:2]
        a["legacy_alias"], b["legacy_alias"] = b["legacy_alias"], a["legacy_alias"]
        with self.assertRaisesRegex(ValueError, "Historical alias"):
            audit.validate_observation_aliases(self.root, broken)

    def test_one_primary_type_with_independent_attribute_links(self):
        functional = self.rows("Functional Requirements")
        nfr = self.rows("Non Functional Requirements")
        coverage = self.rows("Coverage Report")
        audit.validate_requirement_partition(functional, nfr, coverage)
        self.assertTrue(any(row[0] == "NET-RQ-06" for row in functional))
        self.assertFalse(any(row[0] == "NET-RQ-06" for row in nfr))
        self.assertTrue(any(row[:2] == ["requirement_attribute", "NET-RQ-06 | Performance"]
                            for row in self.rows("References")))
        with self.assertRaisesRegex(ValueError, "two primary views"):
            audit.validate_requirement_partition(functional, nfr + [functional[0]], coverage)
        with self.assertRaisesRegex(ValueError, "exactly one row"):
            audit.validate_requirement_partition(functional, nfr, coverage + [["NFR-OBS:probe"]])

    def test_separate_subject_id_and_source_unit(self):
        rows = self.rows("Observed NFR Constraints")
        self.assertEqual(len({row[0] for row in rows}), len(rows))
        self.assertTrue(all(row[0].startswith("NFR-OBS:") and row[9].startswith("XPR-KU-") for row in rows))
        self.assertGreater(sum(row[9] == "XPR-KU-00290" for row in rows), 1)
        self.assertTrue(all(row[0].startswith("CONTRACT-REF:") and row[8].startswith("XPR-KU-")
                            for row in self.rows("Recovered Contracts")))

    def test_original_review_cohort_is_preserved_by_persistent_identity(self):
        from project_management_semantic_review import preserve_original_cohort

        _, units, indexed, _ = audit.knowledge_inventory(self.root, self.catalog)
        cohort = preserve_original_cohort(self.root, units)
        self.assertEqual(len(cohort), 436)
        self.assertEqual(len({row[0] for row in cohort}), 436)
        self.assertTrue(all(row[3] == indexed[row[0]]["sha256"] for row in cohort))

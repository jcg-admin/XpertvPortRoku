"""Impide mezclar expedientes de ingeniería con resultados de otro paquete."""

from copy import deepcopy
import json
from pathlib import Path
import sys
import unittest

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import project_management_roku_native as native


class C06EvidenceClassesTests(unittest.TestCase):
    def setUp(self):
        root = TOOLS.parents[1]
        self.scope = json.loads((root / native.C06_SCOPE).read_bytes())
        self.physical = json.loads((root / native.CONSOLIDATED_PHYSICAL).read_bytes())

    def test_partitions_unique_evidence_not_assertions(self):
        groups = native.c06_evidence_classes(self.scope, self.physical)
        self.assertEqual({key: len(paths) for key, paths in groups.items()},
                         {"unit": 1, "integration": 1, "functional_model": 7,
                          "physical_aggregate_0005": 1})

    def test_duplicate_across_fronts_rejected(self):
        self.scope["fronts"][1]["evidence"].update(self.scope["fronts"][0]["evidence"])
        with self.assertRaisesRegex(ValueError, "Repeated"):
            native.c06_evidence_classes(self.scope, self.physical)

    def test_unclassified_evidence_rejected(self):
        self.scope["fronts"][0]["evidence"]["unclassified"] = "fake"
        with self.assertRaisesRegex(ValueError, "classification"):
            native.c06_evidence_classes(self.scope, self.physical)

    def test_does_not_launder_physical_pass(self):
        for field, false_state in (("physical_execution", "PASS"), ("acceptance", "accepted")):
            with self.subTest(field=field):
                invalid = deepcopy(self.scope)
                invalid[field] = false_state
                with self.assertRaisesRegex(ValueError, "Unqualified"):
                    native.c06_evidence_classes(invalid, self.physical)
        self.physical["individual_case_mapping_verified"] = True
        with self.assertRaisesRegex(ValueError, "Unqualified"):
            native.c06_evidence_classes(self.scope, self.physical)

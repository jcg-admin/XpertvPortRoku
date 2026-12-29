"""Controles del límite de evidencia del delta offline para Modelo B."""

import json
import unittest

from lab0010_source_delta import verify_plan


CANDIDATE = "a" * 40
PLAN = dict(scope="roku_embedded_source_assembly_simulation", source_revision=CANDIDATE,
            package_generated=False, runtime="NOT_RUN", authorization="NOT_CONFERRED",
            planned_source_inventories={"xupertv-app": {"manifest": {}},
                                        "xupertv-lib": {"manifest": {}}})


class SourceDeltaTests(unittest.TestCase):
    def check(self, **changes):
        raw = json.dumps(PLAN | changes).encode()
        return verify_plan(raw, raw, CANDIDATE)

    def test_identical_source_plans_confirm_both_inventories(self):
        self.assertEqual(self.check(), {"xupertv-app": 1, "xupertv-lib": 1})

    def test_nonidentical_runs_are_rejected(self):
        raw = json.dumps(PLAN).encode()
        with self.assertRaisesRegex(ValueError, "not byte-identical"):
            verify_plan(raw, raw + b"\n", CANDIDATE)

    def test_wrong_revision_or_expanded_scope_is_rejected(self):
        for change in (dict(source_revision="b" * 40), dict(package_generated=True),
                       dict(runtime="PASS"), dict(authorization="CONFERRED")):
            with self.subTest(change=change), self.assertRaises(ValueError):
                self.check(**change)

    def test_missing_inventory_is_rejected(self):
        with self.assertRaisesRegex(ValueError, "source inventory"):
            self.check(planned_source_inventories={"xupertv-app": {"manifest": {}}})

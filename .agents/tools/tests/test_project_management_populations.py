"""Prueba integridad y no duplicación de poblaciones actuales."""

import copy
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import project_management_populations as populations
import project_management_reconciliation as audit


class ExecutionPopulationTests(unittest.TestCase):
    ROOT = Path(__file__).resolve().parents[3]

    def setUp(self):
        self.control = audit.read(self.ROOT, populations.CONTROL)

    def test_dropped_suite_rejects_a_stale_population(self):
        control = copy.deepcopy(self.control)
        control["campaigns"][1]["suites"].pop()
        with self.assertRaisesRegex(ValueError, "Suite inventory differs"):
            populations.verify_campaigns(self.ROOT, control)

    def test_missing_case_even_after_rehash_is_rejected(self):
        spec = self.control["campaigns"][0]["suites"][0].copy()
        raw = (self.ROOT / spec["log"]).read_bytes()
        amputated = raw.split(b"\n", 1)[1]
        spec["sha256"] = audit.digest(amputated)
        with self.assertRaisesRegex(ValueError, "Incomplete or changed"):
            populations.verify_suite(amputated, spec)

    def test_swapping_same_count_case_is_rejected(self):
        spec = self.control["campaigns"][0]["suites"][0].copy()
        raw = (self.ROOT / spec["log"]).read_bytes()
        altered = raw.replace(b"stale before write", b"unreviewed substitute", 1)
        self.assertNotEqual(raw, altered)
        spec["sha256"] = audit.digest(altered)
        with self.assertRaisesRegex(ValueError, "Incomplete or changed"):
            populations.verify_suite(altered, spec)

    def test_overlap_cannot_become_extra_current_profile(self):
        self.control["campaigns"][2]["selection"] = "current"
        with self.assertRaisesRegex(ValueError, "Missing dashboard profile"):
            populations.verify_campaigns(self.ROOT, self.control)

    def test_duplicate_label_fails_before_counting(self):
        with self.assertRaisesRegex(ValueError, "Duplicate case"):
            populations.outcomes(b"PASS same\nPASS same\n")

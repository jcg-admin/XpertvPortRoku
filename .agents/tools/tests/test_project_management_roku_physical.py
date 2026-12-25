"""Pruebas de integridad y no atribución de la campaña física."""

from copy import deepcopy
import json
from pathlib import Path
import unittest

import project_management_roku_physical as physical

ROOT = Path(__file__).resolve().parents[3]


class RokuPhysicalEvidenceTests(unittest.TestCase):
    def setUp(self):
        self.receipt = json.loads((ROOT / physical.SOURCE).read_bytes())

    def test_bounded_direction_receipt(self):
        physical.validate(self.receipt)

    def test_visual_does_not_imply_audio_subtitles_or_acceptance(self):
        for key, (field, _, _) in physical.EXPECTED.items():
            with self.subTest(case=key):
                receipt = deepcopy(self.receipt)
                receipt["cases"][key][field] = "accepted"
                with self.assertRaisesRegex(ValueError, "physical diagnostic scope"):
                    physical.validate(receipt)
        self.receipt["physical_autonomy_criteria_met"] = 1
        with self.assertRaisesRegex(ValueError, "physical diagnostic scope"):
            physical.validate(self.receipt)

    def test_missing_case_or_status_cannot_be_counted(self):
        self.receipt["cases"].pop("ROKU-LAN-TS-AV")
        with self.assertRaisesRegex(ValueError, "physical diagnostic scope"):
            physical.validate(self.receipt)

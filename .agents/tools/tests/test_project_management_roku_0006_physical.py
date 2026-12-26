"""Verifica que el acta parcial no promueva la cualificación nativa."""

from copy import deepcopy
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import project_management_roku_native as native

ROOT = TOOLS.parents[1]


class PhysicalPartialTests(unittest.TestCase):
    def views(self):
        return {
            "References": {"rows": [["roku_only_0006_physical_not_run", "2.0.56", "proof"]]},
            "Evidence Register": {"rows": []},
            "Traceability Matrix": {"rows": []},
            "Task Board": {"rows": [[native.TASK, *([""] * 20)]]},
            "Product Backlog": {"headers": ["PBI", "PBI outstanding condition"],
                                "rows": [[native.PBI, ""]]},
            "Operational RTM": {"rows": [[native.KEY, *([""] * 12)]]},
        }

    def test_reported_partial_is_not_a_case_pass(self):
        views = self.views()
        summary = {"roku_consolidated_0006": {}}
        native.apply_physical_0006(ROOT, views, summary)
        self.assertEqual(summary["roku_consolidated_0006"],
                         {"physical_campaigns_not_run": 0, "physical_partial_reports": 1})
        self.assertEqual(views["Traceability Matrix"]["rows"][0][1], "EXERCISES_SCOPE")
        self.assertEqual(views["References"]["rows"][0][0], "roku_only_0006_preparation_not_run")
        self.assertIn("no renovada", views["Operational RTM"]["rows"][0][12])

    def test_rejects_physical_pass_or_renewal_promotion(self):
        data = native.audit.read(ROOT, native.PHYSICAL_0006)
        packages = native.audit.read(ROOT, "tests/roku/native/packages.json")
        for mutations in ({"individual_case_mapping_verified": True},
                          {"physical_acceptance": "accepted"},
                          {"observations": {**data["observations"], "session_reused": "renewed"}}):
            with self.subTest(mutations=mutations):
                report = deepcopy(data)
                report.update(mutations)
                with patch.object(native.audit, "read", side_effect=[report, packages]):
                    with self.assertRaisesRegex(ValueError, "Unsupported physical report"):
                        native.apply_physical_0006(ROOT, self.views(), {})

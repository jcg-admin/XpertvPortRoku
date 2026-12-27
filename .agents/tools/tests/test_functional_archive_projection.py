"""Ejercita la proyección histórica sin acreditar fuentes sucesoras."""
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import project_management_functional as functional


class FunctionalArchiveProjectionTests(unittest.TestCase):
    def test_projects_historical_campaign_without_current_row_credit(self):
        root = TOOLS.parents[1]
        receipt = functional.audit.read(root, functional.CURRENT)
        campaign = []
        for suite, spec in receipt["regression"].items():
            for line, label, status in functional.outcomes(functional.checked(root, spec["log"])):
                row = [None] * 16
                row[1:4] = ["Roku local vigente", label, status]
                row[6], row[13] = f"campaign/{suite}.log:{line}", "current"
                row[-2:] = ["unrelated", "evidence"]
                campaign.append(row)
        snapshot = [row[:] for row in campaign]
        sheets = {name: {"rows": []} for name in
                  ("Directed Results", "Evidence Register", "Traceability Matrix")}
        sheets["Test Cases"] = {"rows": campaign}
        sheets["Operational RTM"] = {"rows": [["REC-04", *([None] * 10)]]}
        summary = {"audit_populations": {}}
        with patch("project_management_runtime_moves.verified_source_revision",
                   side_effect=AssertionError("Historical view queried active admission")):
            functional.apply(root, sheets, summary)
        self.assertEqual(campaign, snapshot)
        evidence = summary["functional_recheck"]
        self.assertEqual(evidence["scope"], "historical_revision_only")
        self.assertFalse(evidence["current_sources_qualified"])
        self.assertEqual(evidence["roku_regression_pass"], 362)
        self.assertEqual(evidence["additional_campaign_cases"], 0)

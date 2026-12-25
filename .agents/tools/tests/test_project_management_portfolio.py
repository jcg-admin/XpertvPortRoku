"""Evita promover una acción histórica a obligación operativa."""

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from project_management_portfolio import portfolio


class PortfolioTests(unittest.TestCase):
    def model(self, historical):
        direct = [[f"XPR-COORD-OBL-{n}", n, "direct", "review", "XPR-COORD-01",
                   "PBI", "criterion", "action", "doc/project-management/planning/backlog/direct-obligations.json"]
                  for n in range(1, 6)]
        return {"sheets": {"Action Register": {"rows": direct + [historical]},
                           "Task Board": {"rows": []}}}

    def test_five_obligations_and_separate_historical_action(self):
        ident = "xpr-act-0001-recover-desktop-delta"
        historical = [ident, None, "Historical", "candidate", None, None, None,
                      "Consult", f"doc/project-management/registers/actions/{ident}.rst"]
        result = portfolio(self.model(historical))
        self.assertEqual(sum(row[0] == "direct_obligation" for row in result), 5)
        self.assertEqual([row[1] for row in result if row[0] == "historical_action"], [ident])
        self.assertIsNone(result[-1][4])

    def test_unknown_action_source_cannot_be_an_obligation(self):
        with self.assertRaisesRegex(ValueError, "Unrecognized action authority"):
            portfolio(self.model(["XPR-COORD-OBL-ERR", 6, "Spoof", "review", None, None, None,
                                  "Consult", "notes.rst"]))

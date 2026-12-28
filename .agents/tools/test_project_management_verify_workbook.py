"""Contratos estrictos de las fórmulas emitidas por el Dashboard."""
import unittest

from project_management_verify_workbook import resolved


class DashboardFormulaTests(unittest.TestCase):
    def setUp(self):
        self.sheets = {"Remaining Work": {"rows": [
            [None, None, None, "superseded"],
            [None, None, None, "open"],
            [None, None, None, "obsolete"],
            [None, None, None, "Superseded"],
            [None, None, None, "caption+detail (1)"],
        ]}}
        self.range = "'Remaining Work'!$D$6:$D$10"

    def test_dashboard_superseded_and_obsolete_count(self):
        formula = (f'=COUNTIF({self.range},"superseded")'
                   f'+COUNTIF({self.range},"obsolete")')
        self.assertEqual(resolved(formula, self.sheets, {}), 3)

    def test_quoted_criteria_remain_literals(self):
        formula = f'=COUNTIF({self.range},"caption+detail (1)")'
        self.assertEqual(resolved(formula, self.sheets, {}), 1)

    def test_rejects_malformed_compound_formula(self):
        term = f'COUNTIF({self.range},"obsolete")'
        for formula in [f"={term}+", f"={term}+SUM({self.range})",
                        f"={term}++{term}", f"={term}+{term})"]:
            with self.subTest(formula=formula):
                with self.assertRaises(ValueError):
                    resolved(formula, self.sheets, {})


if __name__ == "__main__":
    unittest.main()

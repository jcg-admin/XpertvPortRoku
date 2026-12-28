"""Contratos estrictos de las fórmulas emitidas por el Dashboard."""
import unittest

import project_management_verify_workbook as verifier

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


class DashboardPopulationTests(unittest.TestCase):
    def test_counts_independent_model_obligations(self):
        summary = {"operational": {"dependencies": {}}}
        base = {"summary": summary, "sheets": {}}
        self.assertEqual(verifier.expected_dashboard_formulas(base), 97)
        obligations = {"Modular Backlog": 2, "Remaining Work": 3,
                       "Modular Completion": 3, "Sprint Backlog": 3}
        for sheet, count in obligations.items():
            with self.subTest(sheet=sheet):
                model = {**base, "sheets": {sheet: {}}}
                self.assertEqual(verifier.expected_dashboard_formulas(model), 97 + count)
        with_review = {**summary, "product_value_review": {}}
        self.assertEqual(verifier.expected_dashboard_formulas({**base, "summary": with_review}), 100)
        model = {"summary": with_review, "sheets": dict.fromkeys(obligations, {})}
        self.assertEqual(verifier.expected_dashboard_formulas(model), 111)


if __name__ == "__main__":
    unittest.main()

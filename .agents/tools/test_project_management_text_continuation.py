"""Pruebas de proyección reversible, sin modificar registros fuente."""
from copy import deepcopy
import unittest

from project_management_text_continuation import (
    MAX_CELL_UNITS, CONTINUATION_SHEET, split_text, project_workbook_model, validate_projection,
)


class TextContinuationTests(unittest.TestCase):
    def test_boundary_does_not_split_unicode_scalar(self):
        prefix = "a" * (MAX_CELL_UNITS - 1)
        self.assertEqual(split_text(prefix + "😀z"), [prefix, "😀z"])
        self.assertEqual(split_text("a" * MAX_CELL_UNITS), ["a" * MAX_CELL_UNITS])
        self.assertEqual(split_text("😀" * 40000), ["😀" * 16383, "😀" * 16383, "😀" * 7234])

    def fixture(self):
        text = "a" * 40000 + "😀" * 40000
        return {"summary": {"total": 1}, "sheets": {"Task Board": {
            "headers": ["ID", "Residual"], "rows": [["task-a", text], ["task-b", "short"]], "note": "source",
        }}}

    def test_preserves_rows_keys_and_logical_text(self):
        model = self.fixture()
        original = deepcopy(model)
        projected = project_workbook_model(model)
        self.assertEqual(model, original)
        self.assertEqual(projected["summary"], original["summary"])
        self.assertIn("Text Continuations", projected["sheets"]["Task Board"]["note"])
        self.assertTrue(projected["sheets"]["Task Board"]["note"].startswith("source"))
        self.assertEqual(len(projected["sheets"]["Task Board"]["rows"]), 2)
        self.assertEqual(projected["sheets"]["Task Board"]["rows"][0][0], "task-a")
        parts = projected["sheets"][CONTINUATION_SHEET]["rows"]
        self.assertGreater(len(parts), 2)
        self.assertEqual(parts[0][:6], ["Task Board", 6, 2, "Residual", "task-a", 2])
        validate_projection(projected)
        rebuilt = projected["sheets"]["Task Board"]["rows"][0][1] + "".join(p[-1] for p in parts)
        self.assertEqual(rebuilt, original["sheets"]["Task Board"]["rows"][0][1])

    def test_rejects_mutated_missing_or_reordered_parts(self):
        for mode in ("missing", "reordered", "mutated", "wrong-owner", "missing-logical"):
            with self.subTest(mode=mode), self.assertRaises(ValueError):
                candidate = project_workbook_model(self.fixture())
                parts = candidate["sheets"][CONTINUATION_SHEET]["rows"]
                if mode == "missing":
                    parts.pop()
                elif mode == "reordered":
                    parts[0], parts[1] = parts[1], parts[0]
                elif mode == "mutated":
                    parts[0][-1] = "corrupt"
                elif mode == "wrong-owner":
                    parts[0][4] = "other-task"
                else:
                    candidate.pop("logical_long_cells")
                validate_projection(candidate)

    def test_small_models_unchanged(self):
        model = {"summary": {}, "sheets": {"Task Board": {
            "headers": ["ID", "Residual"], "rows": [["a", "short"]], "note": "",
        }}}
        self.assertEqual(project_workbook_model(model), model)
        validate_projection(model)

    def test_reconstructed_observed_cells_must_match_original(self):
        from project_management_text_continuation import verify_observed_continuation
        model = project_workbook_model(self.fixture())
        def read(name, row, col):
            return model["sheets"][name]["rows"][row - 6][col - 1]
        verify_observed_continuation(model, read)
        for coordinate in (("Task Board", 6, 2), (CONTINUATION_SHEET, 6, 7),
                           (CONTINUATION_SHEET, 6, 6)):
            def corrupted(name, row, col):
                return "wrong" if (name, row, col) == coordinate else read(name, row, col)
            with self.subTest(coordinate=coordinate), self.assertRaises(ValueError):
                verify_observed_continuation(model, corrupted)

"""Controla el cambio de raíz sin reescribir localizadores ni aceptar duplicados."""

from pathlib import Path
import tempfile
import unittest

from project_management_source_paths import (
    CURRENT_APP,
    HISTORICAL_APP,
    app_relative,
    current_path,
)


class ManagementSourcePathsTest(unittest.TestCase):

    def test_preserves_locator_and_maps_worktree_in_both_directions(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            for tree in (HISTORICAL_APP, CURRENT_APP):
                product = root / tree
                product.mkdir()
                for locator_root in (HISTORICAL_APP, CURRENT_APP):
                    locator = f"{locator_root}/components/Tasks/example.brs"
                    self.assertEqual(app_relative(locator), "components/Tasks/example.brs")
                    self.assertEqual(current_path(root, locator), product / app_relative(locator))
                self.assertEqual(current_path(root, "doc/example.rst"), root / "doc/example.rst")
                product.rmdir()

    def test_rejects_missing_or_duplicate_product_root(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            locator = f"{HISTORICAL_APP}/source/example.brs"
            with self.assertRaisesRegex(ValueError, "exactly one"):
                current_path(root, locator)
            for tree in (HISTORICAL_APP, CURRENT_APP):
                (root / tree).mkdir()
            with self.assertRaisesRegex(ValueError, "exactly one"):
                current_path(root, locator)

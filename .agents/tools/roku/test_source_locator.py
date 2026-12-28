"""Comprueba la procedencia de los scripts de pruebas Roku."""
import tempfile
import unittest
from pathlib import Path

from source_locator import current_product


PRODUCT = "components/HomeScreen/HomeScreen.brs"
LEGACY = "components/17c82.brs"


class SourceLocatorTests(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.repo = Path(work.name)

    def put(self, name):
        path = self.repo / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("fixture", encoding="utf-8")
        return path

    def test_legacy_root_with_historical_name(self):
        path = self.put(f"XuperTV Roku vmanguangua fixed/{LEGACY}")
        self.assertEqual(current_product(self.repo, PRODUCT), path)

    def test_split_alias_resolves_only_library(self):
        self.put("xupertv-app/src/manifest")
        path = self.put(f"xupertv-lib/src/{PRODUCT}")
        self.assertEqual(current_product(self.repo, LEGACY), path)

    def test_split_layout_refuses_wrong_and_duplicate_owner(self):
        self.put("xupertv-app/src/manifest")
        self.put("xupertv-lib/src/components/Other.brs")
        self.put(f"xupertv-app/src/{PRODUCT}")
        with self.assertRaisesRegex(ValueError, "wrong split root"):
            current_product(self.repo, PRODUCT)
        self.put(f"xupertv-lib/src/{PRODUCT}")
        with self.assertRaisesRegex(ValueError, "ambiguous"):
            current_product(self.repo, PRODUCT)

    def test_layout_refuses_partial_and_mixed_sources(self):
        self.put("xupertv-app/src/manifest")
        with self.assertRaisesRegex(ValueError, "Incomplete"):
            current_product(self.repo, PRODUCT)
        self.put(f"xupertv-roku/{PRODUCT}")
        with self.assertRaisesRegex(ValueError, "Mixed"):
            current_product(self.repo, PRODUCT)


if __name__ == "__main__":
    unittest.main()

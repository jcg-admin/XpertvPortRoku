"""Comprueba identidad histórica con objetos Git, sin certificar fuentes activas."""

import sys
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import project_management_roku_native as native
import project_management_runtime_moves as runtime_moves


class HistoricalProductIdentityTest(unittest.TestCase):
    def test_identity_projection_does_not_check_active_source(self):
        root = Path(__file__).resolve().parents[3]
        sheets = {
            "References": {"rows": []},
            "Traceability Matrix": {"rows": []},
            "Operational RTM": {"rows": [[native.KEY] + [""] * 12]},
        }
        summary = {}
        with patch.object(runtime_moves, "verified_source_revision",
                          side_effect=AssertionError("Active source gate entered")):
            native.apply_product_identity(root, sheets, summary)
        self.assertEqual(summary, {"roku_identity_source_records": 1})
        self.assertEqual(sheets["Traceability Matrix"]["rows"][0][3],
                         "identity_source_only_not_physical_acceptance")

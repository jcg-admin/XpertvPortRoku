"""Mantiene R03 histórico separado de la admisión de fuentes actuales."""

from pathlib import Path
import sys
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / ".agents/tools"))
import project_management_portable_adjudication as adjudication


class PortableR03AttestationTests(unittest.TestCase):
    def test_historical_binding_does_not_query_active_admission(self):
        receipt = adjudication.audit.read(ROOT, adjudication.PROOF + "receipt.json")
        with patch("project_management_runtime_moves.verified_source_revision",
                   side_effect=AssertionError("Unrelated active admission")):
            with patch.object(adjudication, "current_path", create=True,
                              side_effect=AssertionError("Active source read")):
                adjudication.check_r03_source_binding(ROOT, receipt["management_base"])

    def test_other_revision_is_rejected(self):
        with self.assertRaisesRegex(ValueError, "R03 historical source"):
            adjudication.check_r03_source_binding(ROOT, "HEAD")


if __name__ == "__main__":
    unittest.main()

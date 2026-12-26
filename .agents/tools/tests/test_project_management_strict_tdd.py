"""Comprueba cronología y conteos de evidencia TDD local."""

from copy import deepcopy
from pathlib import Path
import sys
import unittest

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))

import project_management_reconciliation as audit
import project_management_runtime_moves as runtime


class StrictTddReceiptTest(unittest.TestCase):
    def setUp(self):
        self.root = TOOLS.parents[1]
        self.proof = audit.read(self.root, runtime.STRICT_TDD_RECEIPT)
        self.prior = audit.read(self.root, runtime.UI_RECEIPT)["source_revision"]

    def test_receipt_matches_current_source_and_four_behaviors(self):
        latest = next((self.root / item for item in
                       (runtime.SEARCH_NATIVE_RECEIPT, runtime.CATALOG_PLAYBACK_RECEIPT, runtime.PORTAL_ROUTING_RECEIPT)
                       if (self.root / item).is_file()), self.root / runtime.STRICT_TDD_RECEIPT)
        wanted = (audit.read(self.root, str(latest.relative_to(self.root)))["source_revision"]
                  if latest.is_file() else self.proof["source_revision"])
        self.assertEqual(runtime.verified_source_revision(self.root), wanted)
        self.assertEqual(len(self.proof["scopes"]), 4)

    def test_rejects_claim_of_red_on_green_revision(self):
        receipt = deepcopy(self.proof)
        scope = receipt["scopes"][0]
        scope["red"]["revision"] = scope["green"]["revision"]
        with self.assertRaisesRegex(ValueError, "RED must precede"):
            runtime.check_strict_tdd(self.root, receipt, self.prior)

    def test_rejects_green_count_not_supported_by_log(self):
        receipt = deepcopy(self.proof)
        receipt["scopes"][0]["green"]["pass"] += 1
        with self.assertRaisesRegex(ValueError, "outcome count"):
            runtime.check_strict_tdd(self.root, receipt, self.prior)


if __name__ == "__main__":
    unittest.main()

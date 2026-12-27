"""Comprueba cronología y conteos de evidencia TDD local."""

from copy import deepcopy
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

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
                       (runtime.SUBTITLE_DELAY_START_RECEIPT, runtime.LIVE_STATUS_NOTICE_RECEIPT, runtime.DISPLAY_MODE_OWNER_RECEIPT, runtime.ACTIVE_PROXY_HANDOFF_RECEIPT, runtime.GRID_PROBE_RESULT_RECEIPT, runtime.GRID_PROBE_DONE_RECEIPT, runtime.DETAIL_CODEC_OWNER_RECEIPT, runtime.GRID_CODEC_TIMER_RECEIPT, runtime.VALUE_SPRINT_RECEIPT, runtime.OWNED_INDEPENDENCE_RECEIPT, runtime.OWN_SPRINT_ROKU_RECEIPT, runtime.NEXT_BOUNDARIES_RECEIPT, runtime.CURRENT_SCOPE_RECEIPT, runtime.BOUNDED_COMPLETION_RECEIPT, runtime.PARALLEL_C06_RECEIPT, runtime.PUBLICATION_CONTINUITY_RECEIPT, runtime.REFERENCE_CUSTODY_RECEIPT, runtime.INTEGRAL_BACKLOG_RECEIPT, runtime.SELECTION_BOUNDARIES_RECEIPT, runtime.MODULAR_PLAYBACK_RECEIPT, runtime.SEARCH_OVERLAY_RECEIPT, runtime.VOD_CAPABILITY_PRESENTATION_RECEIPT, runtime.ATTEMPTS_AND_MEDIA_PATH_RECEIPT, runtime.RESPONSIBILITY_SPLIT_RECEIPT, runtime.P0_PLAYBACK_PORTAL_RECEIPT, runtime.PLAYBACK_BOUNDARIES_RECEIPT, runtime.PLAYER_COMPOSITION_RECEIPT, runtime.SEMANTIC_WAVE_RECEIPT, runtime.CATALOG_CONTEXT_RECEIPT, runtime.MENUS_RECOVERY_RECEIPT,
                        runtime.PARALLEL_CONTINUITY_RECEIPT,
                        runtime.PAUSE_CONTINUITY_RECEIPT,
                        runtime.LOCAL_CONTINUITY_RECEIPT,
                        runtime.DIRECT_PLAY_RECEIPT, runtime.SEARCH_NATIVE_RECEIPT,
                        runtime.CATALOG_PLAYBACK_RECEIPT, runtime.PORTAL_ROUTING_RECEIPT)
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

    def test_rejects_incorrect_active_python_migration_count(self):
        if not (self.root / runtime.LOCAL_CONTINUITY_RECEIPT).is_file():
            self.skipTest("Local Continuity successor not present")
        receipt = audit.read(self.root, runtime.LOCAL_CONTINUITY_RECEIPT)
        runtime.check_local_continuity(self.root, receipt)
        receipt["remaining_python"] -= 1
        with self.assertRaisesRegex(ValueError, "migration scope"):
            runtime.check_local_continuity(self.root, receipt)

    def test_rejects_missing_directed_probe_migration(self):
        if not (self.root / runtime.PAUSE_CONTINUITY_RECEIPT).is_file():
            self.skipTest("Pause Continuity successor not present")
        receipt = audit.read(self.root, runtime.PAUSE_CONTINUITY_RECEIPT)
        runtime.check_pause_continuity(self.root, receipt)
        receipt["migrations"].pop()
        with self.assertRaisesRegex(ValueError, "migration scope"):
            runtime.check_pause_continuity(self.root, receipt)

    def test_rejects_inventory_change_without_integrated_migration(self):
        if not (self.root / runtime.PARALLEL_CONTINUITY_RECEIPT).is_file():
            self.skipTest("Parallel Continuity successor not present")
        receipt = audit.read(self.root, runtime.PARALLEL_CONTINUITY_RECEIPT)
        runtime.check_parallel_continuity(self.root, receipt)
        receipt["remaining_python"] -= 1
        with self.assertRaisesRegex(ValueError, "Unexpected migration"):
            runtime.check_parallel_continuity(self.root, receipt)

    def test_rejects_catalog_replay_migration_count_error(self):
        if not (self.root / runtime.CATALOG_CONTEXT_RECEIPT).is_file():
            self.skipTest("Catalog Context successor not present")
        receipt = audit.read(self.root, runtime.CATALOG_CONTEXT_RECEIPT)
        runtime.check_catalog_context(self.root, receipt)
        receipt["remaining_python"] += 1
        with self.assertRaisesRegex(ValueError, "migration inventory"):
            runtime.check_catalog_context(self.root, receipt)

    def test_rejects_unverified_semantic_characterization(self):
        if not (self.root / runtime.SEMANTIC_WAVE_RECEIPT).is_file():
            self.skipTest("Semantic successor not present")
        receipt = audit.read(self.root, runtime.SEMANTIC_WAVE_RECEIPT)
        runtime.check_semantic_characterizations(self.root, receipt)
        receipt["characterizations"][0]["after"]["sha256"] = "0" * 64
        with self.assertRaisesRegex(ValueError, "characterization evidence"):
            runtime.check_semantic_characterizations(self.root, receipt)

    def test_rejects_invented_codec_abort_evidence(self):
        if not (self.root / runtime.PLAYER_COMPOSITION_RECEIPT).is_file():
            self.skipTest("Player composition successor not present")
        receipt = audit.read(self.root, runtime.PLAYER_COMPOSITION_RECEIPT)
        runtime.check_player_composition(self.root, receipt)
        receipt["codec_abort"]["red"]["sha256"] = "0" * 64
        with self.assertRaisesRegex(ValueError, "Codec storage log differs"):
            runtime.check_player_composition(self.root, receipt)

    def test_rejects_unverified_product_task_migration(self):
        if not (self.root / runtime.PLAYER_COMPOSITION_RECEIPT).is_file():
            self.skipTest("Player composition successor not present")
        receipt = audit.read(self.root, runtime.PLAYER_COMPOSITION_RECEIPT)
        receipt["remaining_python"] += 1
        with self.assertRaisesRegex(ValueError, "migration inventory"):
            runtime.check_player_composition(self.root, receipt)

    def test_rejects_false_tdd_credit_for_an_equivalent_split(self):
        if not (self.root / runtime.RESPONSIBILITY_SPLIT_RECEIPT).is_file():
            self.skipTest("Responsibility split not present")
        receipt = audit.read(self.root, runtime.RESPONSIBILITY_SPLIT_RECEIPT)
        previous = audit.read(self.root, runtime.P0_PLAYBACK_PORTAL_RECEIPT)["source_revision"]
        runtime.check_characterized_split(self.root, receipt, previous)
        receipt["scopes"] = [{"scope": "not_a_demonstrated_failure"}]
        with self.assertRaisesRegex(ValueError, "cannot claim RED/GREEN"):
            runtime.check_characterized_split(self.root, receipt, previous)

    def test_rejects_duplicate_loopback_transport(self):
        if not (self.root / runtime.DIRECT_PLAY_RECEIPT).is_file():
            self.skipTest("DirectPlay successor not present")
        receipt = audit.read(self.root, runtime.DIRECT_PLAY_RECEIPT)
        path = Path(runtime.DIRECT_PLAY_RECEIPT).with_name("media-loopback.json")
        loopback = audit.read(self.root, str(path))
        self.assertEqual(len(runtime.check_direct_play_outcomes(self.root, receipt)), 4)
        loopback["cases"][0] = deepcopy(loopback["cases"][1])
        with patch.object(runtime.audit, "read", return_value=loopback):
            with self.assertRaisesRegex(ValueError, "transport campaign"):
                runtime.check_direct_play_outcomes(self.root, receipt)


if __name__ == "__main__":
    unittest.main()

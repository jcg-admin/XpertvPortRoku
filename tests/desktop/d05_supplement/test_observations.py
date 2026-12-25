"""Controles sintéticos del validador; no representan una corrida Windows."""
from copy import deepcopy
import unittest

from run_windows import sha, validate_observations


class ObservationTest(unittest.TestCase):
    def test_rejects_missing_and_inconsistent_actuals(self):
        host = {"stage": "environment", "filesystem": "NTFS", "net48_release": 533509,
                "scoped_fixture_only": True, "campaign_0007_started": False}
        content, marker = sha(bytes((14, 25, 36))), sha(b"foreign")
        acl = "acl_denial"
        abrupt = "abrupt_child_reopen"
        rows = [host,
                {"case": acl, "stage": "denied_reopen", "win32_code": 5, "pending_entries": 1,
                 "journal_entries": 1, "diagnostic_basename": "owned.bin", "identity_preserved": True,
                 "owned_sha256_before": content, "owned_sha256_while_denied": content},
                {"case": acl, "stage": "restored_recovery", "file_acl_restored": True,
                 "directory_acl_restored": True, "owned_file_retired": True, "second_retry_silent": True,
                 "sentinel_unchanged": True, "pending_after_retry": 0, "journal_entries_after_retry": 0,
                 "sentinel_sha256": marker},
                {"case": acl, "stage": "cleanup", "fixture_root_removed": True}]
        for variant in ("original_owned", "equal_byte_successor"):
            common = {"case": abrupt, "variant": variant}
            rows.extend([
                {**common, "stage": "checkpoint", "flushed_marker": "FLUSHED",
                 "marker_matches_expected_child": True, "child_alive_at_checkpoint": True,
                 "journal_entries": 1, "owned_sha256": content},
                {**common, "stage": "terminated", "child_exited": True,
                 "child_exit_code": -1, "graceful_child_exit_code": 2},
                {**common, "stage": "fresh_journal_recovery", "child_exit_code": -1,
                 "lease_reacquired": True, "journal_entries_after_retry": 0,
                 "owned_sha256_at_checkpoint": content, "sentinel_sha256": marker, "sentinel_unchanged": True,
                 "original_removed_without_replacement": variant == "original_owned",
                 "successor_identity_distinct": variant == "equal_byte_successor",
                 "successor_identity_preserved": variant == "equal_byte_successor", "successor_sha256": content},
                {**common, "stage": "cleanup", "fixture_root_removed": True},
            ])
        self.assertEqual(validate_observations(rows, 533509), {acl: True, abrupt: True})
        for index, key, invalid, case in [(1, "win32_code", 32, acl), (2, "directory_acl_restored", False, acl),
                                          (9, "child_exit_code", 2, abrupt), (10, "successor_sha256", "", abrupt)]:
            candidate = deepcopy(rows)
            candidate[index][key] = invalid
            self.assertFalse(validate_observations(candidate, 533509)[case])
        self.assertEqual(validate_observations(rows[:-1], 533509), {acl: False, abrupt: False})

"""Controles sintéticos del validador; no representan una corrida Windows."""
from copy import deepcopy
import json
import subprocess
import unittest

from run_windows import MARKERS, collect_cases, sha, validate_observations


class ObservationTest(unittest.TestCase):
    def fixture(self):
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
        rows.extend(
            {"case": acl, "stage": "acl_restore_check", "target": target,
             "verified": True, "introduced_explicit_rule_count": 0,
             "raw_ordered_dacl_equal": True, "dacl_flags_equal": True, "sddl_equal": True,
             "baseline_dacl_count": 4, "restored_dacl_count": 4,
             "baseline_dacl_fingerprint": "a" * 64, "restored_dacl_fingerprint": "a" * 64}
            for target in ("owned_file", "fixture_directory")
        )
        return rows

    def test_acl_requires_real_equivalence_not_just_matching_access(self):
        case = "acl_denial"
        rows = [row for row in self.fixture() if row.get("case") in (None, case)]
        self.assertTrue(validate_observations(rows, 533509, case))
        rows[-1]["sddl_equal"] = False
        self.assertTrue(validate_observations(rows, 533509, case))
        for prop in ("raw_ordered_dacl_equal", "dacl_flags_equal", "verified"):
            modified = deepcopy(rows)
            modified[-1][prop] = False
            self.assertFalse(validate_observations(modified, 533509, case))

    def test_missing_or_foreign_actuals_fail_closed(self):
        case = "abrupt_child_reopen"
        rows = [row for row in self.fixture() if row.get("case") in (None, case)]
        self.assertTrue(validate_observations(rows, 533509, case))
        self.assertFalse(validate_observations(rows[:-1], 533509, case))
        self.assertFalse(validate_observations(self.fixture(), 533509, case))
        rows[-2]["successor_sha256"] = ""
        self.assertFalse(validate_observations(rows, 533509, case))

    def test_acl_failure_does_not_preempt_abrupt_case(self):
        calls = []

        def invoke(args, **kw):
            case = args[-1]
            calls.append(case)
            if case == "acl_denial":
                return subprocess.CompletedProcess(args, 1, b"", b"Fixture directory ACL restoration")
            rows = [row for row in self.fixture() if row.get("case") in (None, case)]
            stdout = "\n".join(["OBS " + json.dumps(row) for row in rows] + [MARKERS[case]])
            return subprocess.CompletedProcess(args, 0, stdout.encode(), b"")

        reports = collect_cases("synthetic.exe", tuple(MARKERS), 533509, invoke)
        self.assertEqual(calls, list(MARKERS))
        self.assertEqual([report["observed"] for report, _, _ in reports], ["REVIEW", "PASS"])
        self.assertEqual(reports[0][2], b"Fixture directory ACL restoration")


if __name__ == "__main__":
    unittest.main()

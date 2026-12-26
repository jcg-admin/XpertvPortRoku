"""Comprueba discriminación de los cinco bits y que un cambio no se acepte."""

from copy import deepcopy
import json
from pathlib import Path
from subprocess import CompletedProcess
from unittest import TestCase, main

from run_windows import FLAG_FIELDS, MARKERS, execute_case, explain_flags, sha, validate_observations

CASE = "acl_denial"
HOST = 533509


def fixture():
    """Construye una bitácora sintética; no sustituye evidencia NTFS."""
    content, sentinel = sha(bytes((14, 25, 36))), sha(b"foreign")
    controls = dict(present=True, defaulted=False, protected_acl=False, auto_inherited=True,
                    auto_inherit_required=False)
    result = [
        {"stage": "environment", "filesystem": "NTFS", "net48_release": HOST,
         "scoped_fixture_only": True, "campaign_0007_started": False},
        {"case": CASE, "stage": "denied_reopen", "win32_code": 5, "pending_entries": 1,
         "journal_entries": 1, "diagnostic_basename": "owned.bin", "identity_preserved": True,
         "owned_sha256_before": content, "owned_sha256_while_denied": content},
    ]
    for target in ("owned_file", "fixture_directory"):
        result.append({
            "case": CASE, "stage": "acl_restore_check", "target": target, "verified": True,
            "raw_ordered_dacl_equal": True, "dacl_flags_equal": True, "sddl_equal": True,
            "introduced_explicit_rule_count": 0, "baseline_dacl_count": 3, "restored_dacl_count": 3,
            "baseline_dacl_fingerprint": "a" * 64, "restored_dacl_fingerprint": "a" * 64,
            "restoration_classification": "exact_ordered_dacl_and_flags",
            "dacl_flags_before": dict(controls), "dacl_flags_after": dict(controls),
            "dacl_flags_changed": dict.fromkeys(FLAG_FIELDS, False),
        })
    return result + [
        {"case": CASE, "stage": "restored_recovery", "file_acl_restored": True,
         "directory_acl_restored": True, "owned_file_retired": True, "second_retry_silent": True,
         "sentinel_unchanged": True, "pending_after_retry": 0, "journal_entries_after_retry": 0,
         "sentinel_sha256": sentinel},
        {"case": CASE, "stage": "cleanup", "fixture_root_removed": True},
    ]


class FlagTest(TestCase):
    def test_only_sddl_representation_can_differ(self):
        rows = fixture()
        rows[2]["sddl_equal"] = False
        self.assertTrue(validate_observations(rows, HOST, CASE))

    def test_recovery_cannot_precede_denial(self):
        rows = fixture()
        rows[1], rows[4] = rows[4], rows[1]
        self.assertFalse(validate_observations(rows, HOST, CASE))

    def test_counters_require_json_integers(self):
        for index, key, value in ((1, "pending_entries", True),
                                  (2, "introduced_explicit_rule_count", False),
                                  (4, "journal_entries_after_retry", False)):
            with self.subTest(key=key):
                rows = fixture()
                rows[index][key] = value
                self.assertFalse(validate_observations(rows, HOST, CASE))

    def test_pass_marker_must_follow_all_observations(self):
        observations = ["OBS " + json.dumps(row) for row in fixture()]
        for lines, expected in (([MARKERS[CASE]] + observations, "REVIEW"),
                                (observations + [MARKERS[CASE]], "PASS")):
            def invoke(args, **kwargs):
                return CompletedProcess(args, 0, "\n".join(lines).encode(), b"")
            record, _, _ = execute_case(Path("synthetic.exe"), CASE, HOST, invoke)
            self.assertEqual(record["observed"], expected)

    def test_duplicate_json_keys_cannot_supply_acceptance(self):
        original = ["OBS " + json.dumps(row) for row in fixture()]
        for index, marker, duplicate in (
            (1, '"win32_code": 5', '"win32_code": 32, "win32_code": 5'),
            (2, '"present": true', '"present": false, "present": true'),
        ):
            with self.subTest(index=index):
                lines = list(original)
                lines[index] = lines[index].replace(marker, duplicate, 1)
                self.assertNotEqual(lines, original)

                def invoke(args, **kwargs):
                    return CompletedProcess(args, 0, "\n".join(lines + [MARKERS[CASE]]).encode(), b"")

                report, _, _ = execute_case(Path("synthetic.exe"), CASE, HOST, invoke)
                self.assertEqual(report["observed"], "REVIEW")
                self.assertFalse(report["observation_validation"])

    def test_invalid_target_type_cannot_drop_the_report(self):
        for malformed in ([], {}, 5):
            with self.subTest(target=malformed):
                rows = fixture()
                rows[2]["target"] = malformed

                def invoke(args, **kwargs):
                    lines = ["OBS " + json.dumps(row) for row in rows] + [MARKERS[CASE]]
                    return CompletedProcess(args, 0, "\n".join(lines).encode(), b"")

                report, stdout, _ = execute_case(Path("synthetic.exe"), CASE, HOST, invoke)
                self.assertEqual(report["observed"], "REVIEW")
                self.assertEqual(report["stdout_sha256"], sha(stdout))
                self.assertEqual(set(report["acl_flag_comparison"]), {"fixture_directory"})

    def test_each_flag_is_identified_without_passing(self):
        for flag in sorted(FLAG_FIELDS):
            with self.subTest(flag=flag):
                rows = fixture()
                one = rows[3]
                previous = one["dacl_flags_before"][flag]
                one["dacl_flags_after"][flag] = not previous
                one["dacl_flags_changed"][flag] = True
                one["dacl_flags_equal"] = False
                self.assertEqual(explain_flags(one), {"consistent": True, "changed": {flag: [previous, not previous]}})
                self.assertFalse(validate_observations(rows, HOST, CASE))
                corrupted = deepcopy(one)
                corrupted["dacl_flags_changed"][flag] = False
                self.assertFalse(explain_flags(corrupted)["consistent"])

    def test_launch_error_does_not_leak_private_path(self):
        def invoke(*args, **kwargs):
            raise FileNotFoundError(2, "test-only exception", "synthetic-private/path")
        result, _, stderr = execute_case(Path("synthetic.exe"), CASE, HOST, invoke)
        self.assertEqual(result["observed"], "REVIEW")
        self.assertNotIn(b"synthetic-private", stderr)
        self.assertIn(b"errno=2", stderr)

    def test_partial_failure_returns_flag_diagnostic_without_acceptance(self):
        rows = fixture()[:4]
        state = rows[3]
        state["dacl_flags_after"]["protected_acl"] = True
        state["dacl_flags_changed"]["protected_acl"] = True
        state["dacl_flags_equal"] = False

        def invoke(args, **kwargs):
            self.assertEqual(args[-1], CASE)
            stdout = "\n".join("OBS " + json.dumps(row) for row in rows)
            return CompletedProcess(args, 1, stdout.encode(), b"Fixture directory ACL restoration")

        record, _, _ = execute_case(Path("synthetic.exe"), CASE, HOST, invoke)
        self.assertEqual(record["observed"], "REVIEW")
        self.assertEqual(record["acl_flag_comparison"]["fixture_directory"]["changed"],
                         {"protected_acl": [False, True]})
        self.assertEqual(list(MARKERS), [CASE])


if __name__ == "__main__":
    main()

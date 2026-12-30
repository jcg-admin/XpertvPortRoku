"""La admisión de rediseño no depende de evidencia declarada por el solicitante."""
import json
import unittest

from laboratory_profiles import LEGACY, select_laboratory, parse_reviewed_profile


class Lab0013Tests(unittest.TestCase):
    def test_pending_profile_never_authorizes_candidate(self):
        with self.assertRaisesRegex(ValueError, "Unqualified or pending"):
            select_laboratory("f" * 40)

    def test_exact_reviewed_candidate_requires_fixed_red_and_recipe(self):
        from lab0013_qualification import PRIMARY_RED
        profile = dict(schema="xpr_reviewed_laboratory_v1", laboratory="LAB-0013",
                       source_revision="f" * 40, red_revision=PRIMARY_RED,
                       functional_recipe="integral-redesign-v1",
                       baseline_sha256=LEGACY.baseline_sha256)
        self.assertEqual(parse_reviewed_profile(profile, "f" * 40, laboratory="LAB-0013").red_revision,
                         PRIMARY_RED)
        for change in ({"red_revision": "a" * 40}, {"source_revision": None},
                       {"functional_recipe": "arbitrary-command"}, {"baseline_sha256": "b" * 64}):
            with self.subTest(change=change), self.assertRaises(ValueError):
                parse_reviewed_profile(profile | change, "f" * 40, laboratory="LAB-0013")
        with self.assertRaises(ValueError):
            parse_reviewed_profile(profile, "e" * 40, laboratory="LAB-0013")

    def test_exact_case_identity_order_and_summary(self):
        from lab0013_qualification import validate_observations
        expected = {"rows": [["PASS", "First"], ["FAIL", "Second"]], "summaries": [1]}
        raw = b'PASS {"label":"First"}\nFAIL {"label":"Second"}\nFAILURES= 1\n'
        validate_observations(raw, expected)
        for tampered in (raw.replace(b"Second", b"Other"), raw.replace(b"FAILURES= 1", b"FAILURES= 0"),
                         raw.replace(b"FAIL ", b"PASS "), raw.replace(b"PASS ", b"PASS ", 1) + raw,
                         b'FAIL {"label":"Second"}\nPASS {"label":"First"}\nFAILURES= 1\n'):
            with self.subTest(tampered=tampered), self.assertRaises(ValueError):
                validate_observations(tampered, expected)

    def test_unknown_or_empty_case_manifest_is_denied(self):
        from lab0013_qualification import reviewed_cases
        with self.assertRaises(ValueError):
            reviewed_cases({})
        with self.assertRaises(ValueError):
            reviewed_cases({"unknown executable": {"rows": [], "summaries": []}})

    def test_reviewed_manifest_includes_three_distinct_red_trees(self):
        from lab0013_qualification import CASES_PATH, COHORTS, reviewed_cases
        cases = reviewed_cases(json.loads(CASES_PATH.read_bytes()))
        self.assertEqual(len({red for _, _, red in COHORTS if red}), 3)
        self.assertEqual(sum(row[0] == "FAIL" for entry in cases.values() for row in entry["rows"]), 9)
        reduced = dict(cases)
        reduced.pop(next(iter(reduced)))
        with self.assertRaises(ValueError):
            reviewed_cases(reduced)

    def test_versioned_profile_is_pending_or_selects_only_exact_cut(self):
        from laboratory_profiles import REDESIGN_PROFILE_PATH
        from lab0013_qualification import PRIMARY_RED
        record = json.loads(REDESIGN_PROFILE_PATH.read_bytes())
        if record["source_revision"] is None:
            self.assertIsNone(record["red_revision"])
        else:
            selected = select_laboratory(record["source_revision"])
            self.assertEqual(selected.laboratory, "LAB-0013")
            self.assertEqual(selected.red_revision, PRIMARY_RED)
            self.assertEqual(selected.source_revision, record["source_revision"])
        with self.assertRaises(ValueError):
            select_laboratory("f" * 40)

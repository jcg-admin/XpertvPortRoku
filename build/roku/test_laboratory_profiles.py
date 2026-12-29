"""Una política revisada independiente selecciona el corte y la receta fija."""

import unittest

from laboratory_profiles import LEGACY, select_laboratory, parse_reviewed_profile


class LaboratoryProfileTests(unittest.TestCase):
    def setUp(self):
        self.profile = dict(schema="xpr_reviewed_laboratory_v1", laboratory="LAB-0011",
                            source_revision="a" * 40, red_revision="b" * 40,
                            functional_recipe="native-subtitle-recovery-v1",
                            baseline_sha256=LEGACY.baseline_sha256)

    def test_historical_cut_retains_original_selection(self):
        self.assertEqual(select_laboratory(LEGACY.source_revision), LEGACY)

    def test_reviewed_profile_binds_exact_source_and_red(self):
        result = parse_reviewed_profile(self.profile, self.profile["source_revision"])
        self.assertEqual(result.source_revision, "a" * 40)
        self.assertEqual(result.red_revision, "b" * 40)

    def test_reject_arbitrary_recipe_path_or_extra_commands(self):
        for change in (dict(functional_recipe="local-script.py"),
                       dict(command=["sh", "anything"]), dict(baseline_sha256="c" * 64)):
            with self.subTest(change=change), self.assertRaises(ValueError):
                parse_reviewed_profile(self.profile | change, "a" * 40)

    def test_reject_pending_unknown_or_same_red_cut(self):
        for change in (dict(source_revision=None), dict(red_revision=None),
                       dict(red_revision="a" * 40), dict(source_revision="c" * 40)):
            with self.subTest(change=change), self.assertRaises(ValueError):
                parse_reviewed_profile(self.profile | change, "a" * 40)

    def test_pending_production_profile_denies_new_cut(self):
        with self.assertRaisesRegex(ValueError, "Unqualified or pending"):
            select_laboratory("a" * 40)

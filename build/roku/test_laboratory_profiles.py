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

    def test_lab0012_pending_profile_does_not_admit_a_new_cut(self):
        from laboratory_profiles import NEXT_PROFILE_PATH
        import json
        from unittest.mock import patch

        record = json.loads(NEXT_PROFILE_PATH.read_bytes())
        record.update(source_revision=None, red_revision=None)
        read_bytes = type(NEXT_PROFILE_PATH).read_bytes

        def read_override(path):
            if path == NEXT_PROFILE_PATH:
                return json.dumps(record).encode()
            return read_bytes(path)

        with patch.object(type(NEXT_PROFILE_PATH), "read_bytes", read_override):
            with self.assertRaisesRegex(ValueError, "Unqualified or pending"):
                select_laboratory("d" * 40)

    def test_effective_lab0012_profile_is_either_pending_or_exact(self):
        from laboratory_profiles import NEXT_PROFILE_PATH
        from lab0012_qualification import SEEK_RED
        import json

        record = json.loads(NEXT_PROFILE_PATH.read_bytes())
        self.assertEqual(record["laboratory"], "LAB-0012")
        self.assertEqual(record["functional_recipe"], "native-playback-continuity-v1")
        self.assertEqual(record["baseline_sha256"], LEGACY.baseline_sha256)
        if record["source_revision"] is None:
            self.assertIsNone(record["red_revision"])
        else:
            selected = select_laboratory(record["source_revision"])
            self.assertEqual(selected.laboratory, "LAB-0012")
            self.assertEqual(selected.source_revision, record["source_revision"])
            self.assertEqual(selected.red_revision, SEEK_RED)
            self.assertEqual(record["red_revision"], SEEK_RED)

    def test_reviewed_lab0012_profile_requires_fixed_red_and_exact_revision(self):
        from laboratory_profiles import NEXT_PROFILE_PATH
        from lab0012_qualification import SEEK_RED
        import json

        record = json.loads(NEXT_PROFILE_PATH.read_bytes())
        record.update(source_revision="d" * 40, red_revision=SEEK_RED)
        selected = parse_reviewed_profile(record, "d" * 40, laboratory="LAB-0012")
        self.assertEqual(selected.red_revision, SEEK_RED)
        self.assertEqual(selected.source_revision, "d" * 40)
        with self.assertRaisesRegex(ValueError, "Unqualified or pending"):
            parse_reviewed_profile(record, "e" * 40, laboratory="LAB-0012")

    def test_unapproved_red_cannot_be_selected_by_editing_profile(self):
        from laboratory_profiles import NEXT_PROFILE_PATH
        import json
        from unittest.mock import patch

        record = json.loads(NEXT_PROFILE_PATH.read_bytes())
        record.update(source_revision="d" * 40, red_revision="e" * 40)
        read_bytes = type(NEXT_PROFILE_PATH).read_bytes

        def read_override(path):
            if path == NEXT_PROFILE_PATH:
                return json.dumps(record).encode()
            return read_bytes(path)

        with patch.object(type(NEXT_PROFILE_PATH), "read_bytes", read_override):
            with self.assertRaisesRegex(ValueError, "Unqualified or pending LAB-0012 RED"):
                select_laboratory("d" * 40)

import unittest

from aac_timeline import check_aac_timeline


class AacTimelineTest(unittest.TestCase):
    def test_continuous_languages_with_independent_offsets(self):
        check_aac_timeline([
            {"eng": [90_500, 92_420], "spa": [91_000]},
            {"eng": [94_340], "spa": [92_920, 94_840]},
        ], {"eng", "spa"})

    def test_pts_wrap(self):
        modulus = 1 << 33
        check_aac_timeline([
            {"eng": [modulus - 3000, modulus - 1080]},
            {"eng": [840, 2760]},
        ], {"eng"})

    def test_gap_duplicate_and_reset(self):
        for next_pts in (3840, 0, 100):
            with self.subTest(next_pts=next_pts):
                with self.assertRaisesRegex(ValueError, "eng.*segment 1"):
                    check_aac_timeline([
                        {"eng": [0], "spa": [500]},
                        {"eng": [next_pts], "spa": [2420]},
                    ], {"eng", "spa"})

    def test_missing_language_cannot_borrow_another_timeline(self):
        with self.assertRaisesRegex(ValueError, "inventory"):
            check_aac_timeline([
                {"eng": [0], "spa": [500]},
                {"eng": [1920]},
            ], {"eng", "spa"})

    def test_requires_at_least_one_unit_per_expected_track_and_segment(self):
        with self.assertRaisesRegex(ValueError, "no access units"):
            check_aac_timeline([{"eng": []}], {"eng"})

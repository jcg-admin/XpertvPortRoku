"""Pruebas del contrato de selección explícita de pistas del anfitrión."""

import unittest

from track_selection import select_track_maps


class TrackSelectionTest(unittest.TestCase):
    def setUp(self):
        self.streams = [
            {"index": 3, "codec_type": "audio", "tags": {"language": "spa"}},
            {"index": 5, "codec_type": "subtitle", "tags": {"language": "eng"}},
            {"index": 2, "codec_type": "audio", "tags": {"language": "eng"}},
            {"index": 7, "codec_type": "subtitle", "tags": {"language": "spa"}},
        ]

    def test_independent_languages_resolve_exact_indices(self):
        self.assertEqual(select_track_maps(self.streams, "eng", "spa"), ("0:2", "0:7"))
        self.assertEqual(select_track_maps(reversed(self.streams), "eng", "spa"), ("0:2", "0:7"))

    def test_subtitle_off_and_missing_audio(self):
        self.assertEqual(select_track_maps(self.streams, "spa", None), ("0:3",))
        with self.assertRaises(ValueError):
            select_track_maps(self.streams, "fra", None)

    def test_no_guess_with_ambiguous_language(self):
        duplicate = {"index": 9, "codec_type": "audio", "tags": {"language": "eng"}}
        with self.assertRaises(ValueError):
            select_track_maps([*self.streams, duplicate], "eng", "spa")

    def test_duplicate_or_invalid_stream_indices_are_not_admitted(self):
        for index in (7, True, -1, "4"):
            with self.subTest(index=index), self.assertRaises(ValueError):
                select_track_maps([*self.streams,
                                   {"index": index, "codec_type": "audio", "tags": {"language": "eng"}}],
                                  "spa", "eng")

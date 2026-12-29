"""Pruebas sintéticas sin codificador ni dispositivo."""

import unittest

from stream_observation import Stream, validate_streams


class StreamObservationTest(unittest.TestCase):
    def setUp(self):
        self.video = Stream("video", "video", "h264", 0, 2000)
        self.spanish = Stream("spanish", "audio", "aac", 0, 2000, "spa")
        self.english = Stream("english", "audio", "aac", 0, 2000, "eng")
        self.caption = Stream("caption", "subtitle", "webvtt", 300, 1500, "spa")
        self.declared = (self.video, self.spanish, self.english, self.caption)

    def test_reordered_observed_streams_match_by_identity(self):
        validate_streams(self.declared, reversed(self.declared), tolerance_ms=25)

    def test_one_track_cannot_substitute_for_another_in_the_same_codec(self):
        swapped_language = Stream("spanish", "audio", "aac", 0, 2000, "eng")
        with self.assertRaisesRegex(ValueError, "metadata"):
            validate_streams(self.declared, (self.video, swapped_language,
                                             self.english, self.caption), tolerance_ms=25)

    def test_missing_and_duplicate_observations_do_not_match(self):
        for observed in (self.declared[:-1], (*self.declared, self.caption)):
            with self.subTest(observed=observed), self.assertRaises(ValueError):
                validate_streams(self.declared, observed, tolerance_ms=25)

    def test_codec_and_timestamps_are_separate_evidence(self):
        cases = (
            (Stream("video", "video", "hevc", 0, 2000), "metadata"),
            (Stream("video", "video", "h264", 26, 2000), "timeline"),
            (Stream("video", "video", "h264", 0, 1974), "timeline"),
        )
        for video, error in cases:
            with self.subTest(video=video), self.assertRaisesRegex(ValueError, error):
                validate_streams(self.declared, (video, *self.declared[1:]), tolerance_ms=25)

    def test_subtitle_can_begin_after_video_and_tolerance_is_inclusive(self):
        caption = Stream("caption", "subtitle", "webvtt", 325, 1475, "spa")
        validate_streams(self.declared, (*self.declared[:-1], caption), tolerance_ms=25)

    def test_invalid_or_unknown_observations_are_not_verified(self):
        for bad in (Stream("caption", "subtitle", "unknown", 300, 1500, "spa"),
                    Stream("caption", "subtitle", "webvtt", 1501, 1500, "spa"),
                    Stream("caption", "subtitle", "webvtt", True, 1500, "spa")):
            with self.subTest(bad=bad), self.assertRaises(ValueError):
                validate_streams(self.declared, (*self.declared[:-1], bad), tolerance_ms=25)
        for tolerance in (-1, True, None):
            with self.subTest(tolerance=tolerance), self.assertRaises(ValueError):
                validate_streams(self.declared, self.declared, tolerance_ms=tolerance)

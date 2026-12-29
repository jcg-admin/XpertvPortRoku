"""Pruebas sin FFmpeg para el oráculo de la matriz sintética."""

from fractions import Fraction
import unittest

from run_synthetic_media_matrix import CASES, check_timeline, check_tracks


class MatrixTest(unittest.TestCase):
    def test_matrix_covers_every_height_rate_and_profile(self):
        self.assertEqual(len(CASES), 12)
        self.assertEqual({(height, fps, pix) for _, height, fps, pix in CASES},
                         {(height, fps, pix) for height in (480, 720, 1080)
                          for fps in (30, 60) for pix in ("yuv420p", "yuv420p10le")})

    def test_timeline_accepts_container_rounding(self):
        self.assertEqual(check_timeline(["0", "0.033", "0.067"], 30, 3), Fraction(67, 1000))

    def test_lost_duplicate_and_gapped_frames_are_rejected(self):
        for frames in (["0", "0.033"], ["0", "0", "0.067"], ["0", "0.033", "0.100"]):
            with self.subTest(frames=frames), self.assertRaises(ValueError):
                check_timeline(frames, 30, 3)

    def test_track_order_and_language_are_not_interchangeable(self):
        tracks = [{"codec_type": "video", "codec_name": "h264"},
                  {"codec_type": "audio", "codec_name": "aac", "tags": {"language": "eng"}},
                  {"codec_type": "audio", "codec_name": "aac", "tags": {"language": "spa"}},
                  {"codec_type": "subtitle", "codec_name": "webvtt", "tags": {"language": "spa"}}]
        check_tracks(tracks, "h264")
        tracks[2]["tags"]["language"] = "eng"
        with self.assertRaises(ValueError):
            check_tracks(tracks, "h264")

"""Pruebas sin FFmpeg para el oráculo de la matriz sintética."""

from fractions import Fraction
import math
import struct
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

    def test_output_geometry_and_pixel_format_are_observed(self):
        from run_synthetic_media_matrix import check_video_shape
        video = {"width": 1280, "height": 720, "pix_fmt": "yuv420p"}
        check_video_shape(video, 1280, 720, "yuv420p")
        for other in (dict(video, height=480), dict(video, pix_fmt="yuv420p10le")):
            with self.assertRaises(ValueError):
                check_video_shape(other, 1280, 720, "yuv420p")

    def test_swapped_asymmetric_tone_is_detected_after_decode(self):
        from run_synthetic_media_matrix import check_tone
        tone = b"".join(struct.pack("<h", int(2000 * math.sin(2 * math.pi * 660 * i / 48000)))
                        for i in range(48000))
        check_tone(tone, 660)
        with self.assertRaises(ValueError):
            check_tone(tone, 440)

    def test_numbered_segments_reject_loss_and_timestamp_discontinuity(self):
        from run_synthetic_media_matrix import check_segments
        segments = [("segment-000.ts", ["0", "0.5"]), ("segment-001.ts", ["1", "1.5"])]
        check_segments(segments, 2, 2, 2)
        for mutated in (segments[:1], [segments[1], segments[0]],
                        [segments[0], ("segment-001.ts", ["1", "2"])]):
            with self.assertRaises(ValueError):
                check_segments(mutated, 2, 2, 2)

    def test_av_audio_boundary_shift_or_drift_is_rejected(self):
        from run_synthetic_media_matrix import check_av_bounds
        source = (Fraction(0), Fraction(2))
        check_av_bounds(source, (Fraction(1, 50), Fraction(99, 50)))
        for output in ((Fraction(3, 100), Fraction(2)), (Fraction(0), Fraction(197, 100))):
            with self.assertRaisesRegex(ValueError, "A/V"):
                check_av_bounds(source, output)

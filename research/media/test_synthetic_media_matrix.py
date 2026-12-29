"""Pruebas sin FFmpeg para el oráculo de la matriz sintética."""

from fractions import Fraction
import math
import struct
import unittest
from pathlib import Path
import shutil
import tempfile
import subprocess
import sys
from unittest.mock import patch

from run_synthetic_media_matrix import CASES, check_timeline, check_tracks, conversion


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

    @unittest.skipUnless(shutil.which("ffmpeg") and shutil.which("ffprobe"),
                         "requires local FFmpeg/FFprobe")
    def test_main10_downscale_preserves_real_output_and_tracks(self):
        with tempfile.TemporaryDirectory() as directory:
            report = conversion(shutil.which("ffmpeg"), shutil.which("ffprobe"),
                                (320, 180, 30, "yuv420p10le"), 2, Path(directory),
                                output_geometry=(160, 90))
            self.assertEqual(report["profile"], "Main 10")
            self.assertEqual((report["width"], report["height"]), (320, 180))
            self.assertEqual((report["output_width"], report["output_height"]), (160, 90))
            self.assertEqual(report["frames"], 60)
            for control in ("output_video_geometry", "decoded_audio_tones",
                            "muxed_tracks", "decoded_video_pts",
                            "av_boundary_preservation", "subtitle_packet_preservation"):
                self.assertEqual(report[control], "PASS")

    def test_invalid_output_size_is_rejected_before_media_work(self):
        with tempfile.TemporaryDirectory() as directory:
            for size in ((322, 180), (160, 100), (159, 90), (0, 0), (False, 90)):
                with self.subTest(size=size), patch("run_synthetic_media_matrix.invoke") as invoke:
                    with self.assertRaisesRegex(ValueError, "output geometry"):
                        conversion("ffmpeg", "ffprobe", (320, 180, 30, "yuv420p10le"),
                                   2, Path(directory), output_geometry=size)
                    invoke.assert_not_called()

    @unittest.skipUnless(shutil.which("ffmpeg") and shutil.which("ffprobe"),
                         "requires local FFmpeg/FFprobe")
    def test_widescreen_480_line_geometry_preserves_widescreen_display(self):
        with tempfile.TemporaryDirectory() as directory:
            result = conversion(shutil.which("ffmpeg"), shutil.which("ffprobe"),
                                (960, 540, 60, "yuv420p10le"), 2, Path(directory),
                                output_geometry=(854, 480))
            self.assertEqual((result["output_width"], result["output_height"]), (854, 480))
            self.assertEqual(result["output_sample_aspect_ratio"], "1280:1281")
            self.assertEqual(result["frames"], 120)
            self.assertEqual(result["output_display_aspect"], "PASS")

    def test_uhd_options_reject_unbounded_or_ambiguous_execution(self):
        script = Path(__file__).with_name("run_synthetic_media_matrix.py")
        for options in (("--seconds", "60", "--uhd-to-hd"),
                        ("--seconds", "2", "--uhd-fps", "60"),
                        ("--seconds", "2", "--uhd-target-height", "480"),
                        ("--seconds", "2", "--uhd-to-hd", "--case-index", "0")):
            with self.subTest(options=options):
                result = subprocess.run([sys.executable, "-B", str(script), *options],
                                        capture_output=True, text=True, timeout=5)
                self.assertEqual(result.returncode, 2)
                self.assertIn("error:", result.stderr)
                self.assertEqual(result.stdout, "")

    def test_display_aspect_rejects_false_square_pixel_claim(self):
        from run_synthetic_media_matrix import check_display_aspect
        scaled = {"width": 854, "height": 480, "sample_aspect_ratio": "1280:1281"}
        check_display_aspect(scaled, Fraction(16, 9))
        for sar in ("1:1", "0:1", "N/A", None):
            with self.subTest(sar=sar), self.assertRaisesRegex(ValueError, "display aspect"):
                check_display_aspect(dict(scaled, sample_aspect_ratio=sar), Fraction(16, 9))

    def test_av_audio_boundary_shift_or_drift_is_rejected(self):
        from run_synthetic_media_matrix import check_av_bounds
        source = (Fraction(0), Fraction(2))
        check_av_bounds(source, (Fraction(1, 50), Fraction(99, 50)))
        for output in ((Fraction(3, 100), Fraction(2)), (Fraction(0), Fraction(197, 100))):
            with self.assertRaisesRegex(ValueError, "A/V"):
                check_av_bounds(source, output)

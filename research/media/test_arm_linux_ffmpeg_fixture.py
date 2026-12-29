"""Caracteriza el oráculo y las mediciones del invitado Linux ARM."""

import unittest

from run_arm_linux_ffmpeg_fixture import SUSTAINED, validate_video, parse_usage


class ArmFixtureTest(unittest.TestCase):
    def setUp(self):
        self.stream = dict(codec_type="video", codec_name="h264",
                           width=854, height=480, duration="60.000",
                           start_time="0.000", avg_frame_rate="30/1",
                           nb_read_frames="1800")

    def test_accepts_complete_sustained_video(self):
        self.assertEqual(validate_video([self.stream], SUSTAINED, "h264"), 1800)

    def test_rejects_missing_frame_shifted_start_and_wrong_duration(self):
        for fields in ({"nb_read_frames": "1799"}, {"start_time": "0.033"},
                       {"duration": "59.966"}, {"nb_read_frames": "N/A"}):
            with self.subTest(fields=fields), self.assertRaises(ValueError):
                validate_video([self.stream | fields], SUSTAINED, "h264")

    def test_rejects_wrong_geometry_cadence_codec_and_extra_stream(self):
        for fields in ({"width": 800}, {"avg_frame_rate": "60/1"},
                       {"codec_name": "hevc"}):
            with self.subTest(fields=fields), self.assertRaises(ValueError):
                validate_video([self.stream | fields], SUSTAINED, "h264")
        with self.assertRaises(ValueError):
            validate_video([self.stream, {"codec_type": "audio"}], SUSTAINED, "h264")

    def test_usage_requires_two_cpu_times_and_positive_peak_rss(self):
        self.assertEqual(parse_usage("2.3 1.2 512\n"),
                         {"user_cpu_seconds": 2.3, "system_cpu_seconds": 1.2,
                          "max_rss_kib": 512})
        for invalid in ("", "nan 0 1024", "1 0 0", "1 -1 1024", "1 0 1024 extra"):
            with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                parse_usage(invalid)

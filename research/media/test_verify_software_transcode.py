"""Pruebas del oráculo: ejecutar el codificador no basta para aprobarlo."""

import unittest

from verify_software_transcode import validate_conversion


def video(codec):
    return dict(codec_type="video", codec_name=codec, width=1280, height=720,
                avg_frame_rate="30/1", nb_read_frames="1800",
                duration="60.000000", start_time="0.000000")


class VerifySoftwareTranscodeTests(unittest.TestCase):
    def test_accepts_exact_video_only_conversion(self):
        self.assertEqual(validate_conversion([video("hevc")], [video("h264")]), 1800)

    def test_rejects_unchanged_codec(self):
        with self.assertRaisesRegex(ValueError, "h264"):
            validate_conversion([video("hevc")], [video("hevc")])

    def test_rejects_frame_drop_despite_nominal_duration(self):
        with self.assertRaisesRegex(ValueError, "frames"):
            validate_conversion([video("hevc")],
                                [dict(video("h264"), nb_read_frames="1799")])

    def test_rejects_rescaled_or_retimed_output(self):
        for fields in ({"width": 640}, {"avg_frame_rate": "25/1"},
                       {"duration": "59.900"}, {"start_time": "1.000"}):
            with self.subTest(fields=fields), self.assertRaises(ValueError):
                validate_conversion([video("hevc")], [dict(video("h264"), **fields)])

    def test_rejects_unexpected_streams(self):
        with self.assertRaisesRegex(ValueError, "one video-only stream"):
            validate_conversion([video("hevc")],
                                [video("h264"), {"codec_type": "audio"}])


if __name__ == "__main__":
    unittest.main()

"""Verificación local de paquetes AVC sin cuadros B, no un decodificador."""
import json
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


PTS_MODULUS = 1 << 33
FRAME_TICKS = 90_000 // 30


def assert_packet_clock(test, clocks, count):
    test.assertEqual(len(clocks), count, "packet count")
    for pts, dts in clocks:
        test.assertIs(type(pts), int, "PTS integer")
        test.assertIs(type(dts), int, "DTS integer")
        test.assertEqual(pts, dts, "no-B presentation/decode timing")
    for before, after in zip(clocks, clocks[1:]):
        for name, previous, current in zip(("PTS", "DTS"), before, after):
            test.assertEqual((current - previous) % PTS_MODULUS,
                             FRAME_TICKS, f"{name} cadence")


class AvcTsPacketClockTest(unittest.TestCase):
    @unittest.skipUnless(shutil.which("ffmpeg") and shutil.which("ffprobe"),
                         "requires installed FFmpeg and FFprobe")
    def test_real_two_second_ts_and_observation_mutations(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "clock.ts"
            subprocess.run([
                "ffmpeg", "-nostdin", "-v", "error", "-f", "lavfi", "-i",
                "testsrc2=size=64x64:rate=30:duration=2", "-an", "-c:v",
                "libx264", "-profile:v", "baseline", "-bf", "0", "-threads",
                "1", "-f", "mpegts", str(path),
            ], check=True, timeout=15)
            data = json.loads(subprocess.check_output([
                "ffprobe", "-v", "error", "-select_streams", "v:0",
                "-show_streams", "-show_packets", "-show_entries",
                "stream=codec_name,time_base,has_b_frames:packet=pts,dts",
                "-of", "json", str(path),
            ], timeout=15))
        [stream] = data["streams"]
        self.assertEqual(stream["codec_name"], "h264")
        self.assertEqual(stream["time_base"], "1/90000")
        self.assertEqual(stream["has_b_frames"], 0)
        clocks = [(packet["pts"], packet["dts"]) for packet in data["packets"]]
        assert_packet_clock(self, clocks, 60)

        missing = clocks[:30] + clocks[31:]
        reordered = clocks[:30] + [clocks[31], clocks[30]] + clocks[32:]
        duplicate = clocks[:30] + [clocks[29]] + clocks[31:]
        shifted = clocks[:30] + [(clocks[30][0], clocks[30][1] + 1)] + clocks[31:]
        for name, changed, count, reason in (
            ("count", missing, 60, "packet count"),
            ("gap", missing, 59, "PTS cadence"),
            ("reordered", reordered, 60, "PTS cadence"),
            ("duplicate", duplicate, 60, "PTS cadence"),
            ("DTS mismatch", shifted, 60, "no-B"),
        ):
            with self.subTest(name=name), self.assertRaisesRegex(AssertionError, reason):
                assert_packet_clock(self, changed, count)

    def test_wrap_and_wrap_gap(self):
        stamps = (PTS_MODULUS - FRAME_TICKS, 0, FRAME_TICKS)
        assert_packet_clock(self, [(pts, pts) for pts in stamps], 3)
        with self.assertRaisesRegex(AssertionError, "PTS cadence"):
            assert_packet_clock(self, [(stamps[0], stamps[0]), (stamps[2], stamps[2])], 2)

"""Controles de publicación progresiva de segmentos sintéticos locales."""

from fractions import Fraction
from pathlib import Path
import tempfile
import unittest

from progressive_hls import completed_segments


PACKET = b"\x47" + bytes(187)
HEADER = "#EXTM3U\n#EXT-X-MEDIA-SEQUENCE:0\n"


class CompletedSegmentsTest(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.root = Path(work.name)
        self.playlist = self.root / "fixture.m3u8"

    def test_unlisted_and_partial_segments_are_not_ready(self):
        (self.root / "segment-000.ts.tmp").write_bytes(PACKET)
        self.assertEqual(completed_segments(self.root), [])
        (self.root / "segment-000.ts").write_bytes(PACKET)
        self.playlist.write_text(HEADER)
        self.assertEqual(completed_segments(self.root), [])
        self.playlist.write_text(HEADER + "#EXTINF:2.0,\nsegment-000.ts\n")
        self.assertEqual(completed_segments(self.root),
                         [(self.root / "segment-000.ts", Fraction(2))])
        (self.root / "segment-001.ts.tmp").write_bytes(PACKET)
        self.assertEqual(len(completed_segments(self.root)), 1)

    def test_missing_malformed_or_outside_segments_are_rejected(self):
        for uri, error in (("segment-000.ts", "missing"),
                           ("../segment-000.ts", "identity"),
                           ("https://example.invalid/segment-000.ts", "identity"),
                           ("segment-001.ts", "identity")):
            with self.subTest(uri=uri):
                self.playlist.write_text(HEADER + f"#EXTINF:2.0,\n{uri}\n")
                with self.assertRaisesRegex(ValueError, error):
                    completed_segments(self.root)
        path = self.root / "segment-000.ts"
        path.write_bytes(PACKET[:-1])
        self.playlist.write_text(HEADER + "#EXTINF:2.0,\nsegment-000.ts\n")
        with self.assertRaisesRegex(ValueError, "packet"):
            completed_segments(self.root)

    def test_unsupported_encryption_or_initialization_tags_never_admit(self):
        (self.root / "segment-000.ts").write_bytes(PACKET)
        entry = "#EXTINF:2.0,\nsegment-000.ts\n"
        for tag in ('#EXT-X-KEY:METHOD=AES-128,URI="https://example.invalid/key"',
                    '#EXT-X-MAP:URI="init.mp4"'):
            with self.subTest(tag=tag):
                self.playlist.write_text(HEADER + tag + "\n" + entry)
                with self.assertRaisesRegex(ValueError, "Unsupported fixture tag"):
                    completed_segments(self.root)

    def test_symlink_duplicate_and_incomplete_manifest_are_rejected(self):
        path = self.root / "segment-000.ts"
        target = self.root / "other.ts"
        target.write_bytes(PACKET)
        path.symlink_to(target)
        entry = "#EXTINF:2.0,\nsegment-000.ts\n"
        self.playlist.write_text(HEADER + entry)
        with self.assertRaisesRegex(ValueError, "missing"):
            completed_segments(self.root)
        path.unlink()
        path.write_bytes(PACKET)
        self.playlist.write_text(HEADER + entry + entry)
        with self.assertRaisesRegex(ValueError, "identity"):
            completed_segments(self.root)
        self.playlist.write_text(HEADER + "#EXTINF:2.0,\n")
        with self.assertRaisesRegex(ValueError, "incomplete"):
            completed_segments(self.root)

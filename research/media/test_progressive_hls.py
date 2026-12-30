"""Controles de publicación progresiva de segmentos sintéticos locales."""

from fractions import Fraction
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

from aac_timeline import check_aac_timeline
from progressive_hls import (PublicationHistory, completed_segments, observe_segment_aac,
                             observe_segment_video, run_fixture, verify_first_segment, verify_segments)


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

@unittest.skipUnless(shutil.which("ffmpeg") and shutil.which("ffprobe"),
                     "requires installed FFmpeg and FFprobe")
class ManifestTimelineTest(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.root = Path(work.name)
        self.playlist = self.root / "fixture.m3u8"
        subprocess.run([
            "ffmpeg", "-nostdin", "-v", "error", "-xerror",
            "-f", "lavfi", "-i", "testsrc2=size=160x90:rate=30:duration=6",
            "-f", "lavfi", "-i", "sine=frequency=440:sample_rate=48000:duration=6",
            "-f", "lavfi", "-i", "sine=frequency=660:sample_rate=48000:duration=6",
            "-map", "0:v", "-map", "1:a", "-map", "2:a",
            "-c:v", "libx264", "-preset", "ultrafast", "-threads:v", "2",
            "-pix_fmt", "yuv420p", "-g", "60", "-sc_threshold", "0",
            "-fps_mode", "passthrough", "-c:a", "aac",
            "-metadata:s:a:0", "language=eng", "-metadata:s:a:1", "language=spa",
            "-f", "hls", "-hls_time", "2", "-hls_list_size", "0",
            "-hls_flags", "temp_file+independent_segments",
            "-hls_segment_filename", str(self.root / "segment-%03d.ts"), str(self.playlist),
        ], check=True, timeout=20)

    def test_rejects_duration_from_manifest_instead_of_decoded_timeline(self):
        original = self.playlist.read_text(encoding="ascii")
        published = completed_segments(self.root)
        self.assertEqual([duration for _, duration in published], [Fraction(2)] * 3)
        # El control positivo conserva las mismas pistas y unidades AAC.
        self.assertLessEqual(verify_segments("ffprobe", published), 90)
        shortened = original.replace("#EXTINF:2.000000,", "#EXTINF:1.000000,", 1)
        redistributed = shortened.replace("#EXTINF:2.000000,", "#EXTINF:3.000000,", 1)
        for case, manifest, expected_sum in (
                ("shortened", shortened, Fraction(5)),
                ("redistributed", redistributed, Fraction(6))):
            with self.subTest(case=case):
                self.playlist.write_text(manifest, encoding="ascii")
                altered = completed_segments(self.root)
                self.assertEqual([path for path, _ in altered], [path for path, _ in published])
                self.assertEqual(altered[0][1], Fraction(1))
                self.assertEqual(sum(duration for _, duration in altered), expected_sum)
                with self.assertRaisesRegex(ValueError, "manifest duration"):
                    verify_segments("ffprobe", altered)

    def test_first_segment_requires_consistent_observed_duration(self):
        path, duration = completed_segments(self.root)[0]
        verify_first_segment("ffprobe", path, duration)
        with self.assertRaisesRegex(ValueError, "manifest duration"):
            verify_first_segment("ffprobe", path, Fraction(1))

    def test_first_segment_rejects_internal_decoded_audio_gap(self):
        path, duration = completed_segments(self.root)[0]
        verify_first_segment("ffprobe", path, duration)
        altered = self.root / "audio-gap.ts"
        subprocess.run([
            "ffmpeg", "-nostdin", "-v", "error", "-xerror", "-i", str(path),
            "-map", "0:v:0", "-map", "0:a:0", "-map", "0:a:1",
            "-c:v", "copy", "-c:a:0", "copy", "-c:a:1", "aac",
            "-filter:a:1", "aselect=not(between(t\\,0.6\\,0.9))",
            str(altered),
        ], check=True, timeout=20)
        # Demostrar una mutación audiovisual real sin falsear el oráculo.
        _, frames = observe_segment_video("ffprobe", altered)
        tracks = observe_segment_aac("ffprobe", altered)
        self.assertEqual(len(frames), 60)
        self.assertEqual({language for _, language in tracks}, {"eng", "spa"})
        self.assertTrue(all(tracks.values()))
        spanish = next(values for (_, language), values in tracks.items() if language == "spa")
        self.assertGreater(max(b - a for a, b in zip(spanish, spanish[1:])), 1920 + 90)
        with self.assertRaisesRegex(ValueError, "discontinuous PTS"):
            verify_first_segment("ffprobe", altered, duration)

    def test_first_segment_rejects_short_contiguous_audio_boundary(self):
        path, duration = completed_segments(self.root)[0]
        verify_first_segment("ffprobe", path, duration)
        for label, trim in (("tail", "atrim=end=0.7"),
                            ("head", "atrim=start=0.8")):
            with self.subTest(label=label):
                altered = self.root / f"audio-trimmed-{label}.ts"
                subprocess.run([
                    "ffmpeg", "-nostdin", "-v", "error", "-xerror", "-i", str(path),
                    "-map", "0:v:0", "-map", "0:a:0", "-map", "0:a:1",
                    "-c:v", "copy", "-c:a:0", "copy", "-c:a:1", "aac",
                    "-filter:a:1", trim, str(altered),
                ], check=True, timeout=20)
                _, frames = observe_segment_video("ffprobe", altered)
                tracks = observe_segment_aac("ffprobe", altered)
                self.assertEqual(len(frames), 60)
                self.assertEqual({language for _, language in tracks}, {"eng", "spa"})
                self.assertTrue(all(tracks.values()))
                self.assertLessEqual(check_aac_timeline(
                    [tracks], set(tracks), clock_tolerance=90), 90)
                spanish = next(values for (_, language), values in tracks.items() if language == "spa")
                self.assertLess(len(spanish) * 1024 / 48000, 1.5)
                with self.assertRaisesRegex(ValueError, "AAC boundary"):
                    verify_first_segment("ffprobe", altered, duration)

    def test_paced_hevc_first_segment_allows_audio_overlap(self):
        # El audio copiado de MKV puede comenzar antes del cuadro AVC inicial.
        # La cobertura no implica igualdad de los extremos de ambos relojes.
        receipt = run_fixture("ffmpeg", "ffprobe", self.root, cancel=True)
        self.assertEqual(receipt["first_segment_decoded_frames"], 60)
        self.assertEqual(receipt["first_segment_decoded_audio_tracks"], 2)
        self.assertLessEqual(receipt["first_segment_aac_residual_ticks"], 90)
        self.assertTrue(receipt["process_reaped"] and receipt["workspace_released"])


class PublicationHistoryTest(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.root = Path(work.name)
        self.playlist = self.root / "fixture.m3u8"
        self.history = PublicationHistory(self.root)
        self.first = "#EXTINF:2.0,\nsegment-000.ts\n"
        self.second = "#EXTINF:2.0,\nsegment-001.ts\n"
        (self.root / "segment-000.ts").write_bytes(PACKET)
        (self.root / "segment-001.ts").write_bytes(PACKET)

    def publish(self, entries):
        self.playlist.write_text(HEADER + entries, encoding="ascii")
        return self.history.observe()

    def test_append_and_repeat_published_prefix(self):
        self.assertEqual(self.history.observe(), [])
        self.assertEqual(self.publish(""), [])
        self.assertFalse(self.history.ended)
        self.assertEqual(len(self.publish(self.first)), 1)
        self.assertEqual(len(self.publish(self.first + self.second)), 2)
        complete = self.publish(self.first + self.second + "#EXT-X-ENDLIST\n")
        self.assertEqual(complete, self.history.observe())
        self.assertTrue(self.history.ended)

    def test_rollback_of_published_prefix_is_rejected(self):
        self.publish(self.first + self.second)
        with self.assertRaisesRegex(ValueError, "published prefix"):
            self.publish(self.first)

    def test_withdrawal_of_observed_manifest_is_rejected(self):
        self.publish(self.first)
        self.playlist.unlink()
        with self.assertRaisesRegex(ValueError, "manifest disappeared"):
            self.history.observe()

    def test_rewriting_same_size_closed_segment_is_rejected(self):
        self.publish(self.first)
        (self.root / "segment-000.ts").write_bytes(b"\x47" + b"\x01" * 187)
        with self.assertRaisesRegex(ValueError, "published prefix"):
            self.publish(self.first + self.second)

    def test_rewriting_advertised_prefix_duration_is_rejected(self):
        self.publish(self.first)
        with self.assertRaisesRegex(ValueError, "published prefix"):
            self.publish(self.first.replace("2.0", "1.0") + self.second)

    def test_retiring_endlist_is_rejected(self):
        self.publish(self.first + "#EXT-X-ENDLIST\n")
        with self.assertRaisesRegex(ValueError, "completed manifest"):
            self.publish(self.first + self.second + "#EXT-X-ENDLIST\n")
        with self.assertRaisesRegex(ValueError, "completed manifest"):
            self.publish(self.first)

    def test_rejected_update_does_not_replace_previous_identity(self):
        self.publish(self.first)
        path = self.root / "segment-000.ts"
        path.write_bytes(b"\x47" + b"\x01" * 187)
        for _ in range(2):
            with self.assertRaisesRegex(ValueError, "published prefix"):
                self.publish(self.first + self.second)
        # Sólo el prefijo previamente comprobado puede volver a avanzar.
        path.write_bytes(PACKET)
        self.assertEqual(len(self.publish(self.first + self.second)), 2)

    def test_completed_manifest_header_is_immutable(self):
        self.publish("#EXT-X-TARGETDURATION:2\n" + self.first + "#EXT-X-ENDLIST\n")
        with self.assertRaisesRegex(ValueError, "completed manifest"):
            self.publish("#EXT-X-TARGETDURATION:3\n" + self.first + "#EXT-X-ENDLIST\n")

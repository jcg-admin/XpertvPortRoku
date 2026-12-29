"""Controles dirigidos de progreso acotado y recibos del trabajador local."""

from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
from unittest.mock import Mock

from linux_fixture_worker import FixtureWorker, MAX_PROGRESS_BYTES


class LongProgressTest(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.worker = object.__new__(FixtureWorker)
        self.worker.attempt_dir = Path(work.name)
        self.worker.progress_path = self.worker.attempt_dir / "progress.txt"
        metadata = self.worker.attempt_dir.stat()
        self.worker.attempt_identity = (metadata.st_dev, metadata.st_ino)
        self.worker.settled = False
        self.worker.child = Mock()
        self.worker.child.poll.return_value = None
        self.worker.job_id = "owned"
        self.worker.generation = 5
        self.worker.duration = 600
        self.worker.last_progress = 0

    def record(self, seconds):
        return f"out_time_us={seconds * 1_000_000}\nprogress=continue\n".encode()

    def test_large_log_reads_latest_closed_record_not_unfinished_tail(self):
        old = self.record(30)
        prefix = old * (MAX_PROGRESS_BYTES // len(old) + 5)
        self.worker.progress_path.write_bytes(
            prefix + self.record(300) + self.record(450) + b"out_time_us=599000000\n")
        event = self.worker.progress()
        self.assertEqual(event, dict(job_id="owned", generation=5, kind="progress", progress=75))
        self.assertIsNone(self.worker.progress())
        with self.worker.progress_path.open("ab") as stream:
            stream.write(b"progress=continue\n")
        self.assertEqual(self.worker.progress()["progress"], 99)
        self.assertIsNone(self.worker.progress())

    def test_ambiguous_timestamp_record_never_emits_progress(self):
        for first in ("300000000", "N/A", ""):
            with self.subTest(first=first):
                self.worker.progress_path.write_bytes(
                    f"out_time_us={first}\nout_time_us=450000000\nprogress=continue\n".encode())
                self.assertIsNone(self.worker.progress())
                self.assertEqual(self.worker.last_progress, 0)


@unittest.skipUnless(shutil.which("ffmpeg") and shutil.which("ffprobe"),
                     "Requires local FFmpeg and FFprobe")
class WorkerReceiptTest(unittest.TestCase):
    def test_real_quicktime_renamed_mp4_cannot_be_ready(self):
        owner = dict(action="start", job_id="fixture-job", generation=1)
        with tempfile.TemporaryDirectory() as directory:
            with FixtureWorker(Path(directory), owner, paced=False) as worker:
                self.assertEqual(worker.child.wait(timeout=10), 0)
                alternate = worker.attempt_dir / "alternate.mov"
                # Mismas pistas y reloj; el contenedor observado ya no es MP4.
                subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-i", str(worker.output),
                                "-c", "copy", "-f", "mov", str(alternate)],
                               check=True, timeout=10)
                alternate.replace(worker.output)
                self.assertEqual(worker.finish()["kind"], "failed")
                self.assertFalse(worker.output.exists())
                worker.release(dict(owner, action="release"))

    def test_real_wrong_geometry_or_frame_count_cannot_be_ready(self):
        owner = dict(action="start", job_id="fixture-job", generation=1)
        for size, duration, tone in (("320x180", "1", 440), ("160x90", "0.5", 440),
                                     ("160x90", "1", 660)):
            with self.subTest(size=size, duration=duration, tone=tone), tempfile.TemporaryDirectory() as directory:
                with FixtureWorker(Path(directory), owner, paced=False) as worker:
                    self.assertEqual(worker.child.wait(timeout=10), 0)
                    # Artefacto real, decodificable, AVC/AAC, pero de otro perfil.
                    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y",
                                    "-f", "lavfi", "-i",
                                    f"testsrc2=size={size}:rate=20:duration={duration}",
                                    "-f", "lavfi", "-i", f"sine=frequency={tone}:duration={duration}",
                                    "-c:v", "libx264", "-threads", "1", "-c:a", "aac",
                                    str(worker.output)], check=True, timeout=10)
                    outcome = worker.finish()
                    self.assertEqual(outcome["kind"], "failed")
                    self.assertFalse(worker.output.exists())
                    self.assertFalse(worker.progress_path.exists())
                    worker.release(dict(owner, action="release"))

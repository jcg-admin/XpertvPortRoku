"""Comprueba el cierre de un hijo FFmpeg local sin depender de BrightScript."""

import os
from pathlib import Path
import shutil
import tempfile
import time
import unittest

from linux_fixture_worker import FixtureWorker


@unittest.skipUnless(shutil.which("ffmpeg"), "Requires local FFmpeg")
class WorkerReleaseTest(unittest.TestCase):
    def test_cancel_reaps_child_and_release_removes_attempt_before_exit(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            owner = {"job_id": "fixture-job", "generation": 1}
            with FixtureWorker(root, dict(owner, action="start"), paced=True) as worker:
                deadline = time.monotonic() + 5
                while (not worker.output.exists() and worker.child.poll() is None
                       and time.monotonic() < deadline):
                    time.sleep(0.05)
                self.assertIsNone(worker.child.poll())
                self.assertTrue(worker.output.is_file())
                self.assertEqual(worker.cancel(dict(owner, action="cancel"))["kind"],
                                 "cancelled")
                with self.assertRaises(ChildProcessError):
                    os.waitpid(worker.child.pid, os.WNOHANG)
                self.assertFalse(worker.output.exists())
                self.assertFalse(worker.progress_path.exists())
                self.assertEqual(worker.release(dict(owner, action="release"))["kind"],
                                 "released")
                self.assertFalse(worker.attempt_dir.exists())
            self.assertEqual(list(root.iterdir()), [])


    def test_replaced_workspace_never_deletes_unrelated_files_or_acknowledges(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            owner = {"job_id": "fixture-job", "generation": 1}
            with FixtureWorker(root, dict(owner, action="start"), paced=True) as worker:
                deadline = time.monotonic() + 5
                while not worker.output.exists() and worker.child.poll() is None:
                    if time.monotonic() >= deadline:
                        self.fail("Expected owned producer to create workspace output")
                    time.sleep(0.05)
                displaced = root / "displaced"
                unrelated = root / "unrelated"
                unrelated.mkdir()
                (unrelated / "output.mp4").write_bytes(b"other-video")
                (unrelated / "progress.txt").write_bytes(b"other-progress")
                worker.attempt_dir.rename(displaced)
                worker.attempt_dir.symlink_to(unrelated, target_is_directory=True)
                try:
                    with self.assertRaisesRegex(OSError, "workspace identity"):
                        worker.cancel(dict(owner, action="cancel"))
                    with self.assertRaises(ChildProcessError):
                        os.waitpid(worker.child.pid, os.WNOHANG)
                    self.assertEqual((unrelated / "output.mp4").read_bytes(), b"other-video")
                    self.assertEqual((unrelated / "progress.txt").read_bytes(), b"other-progress")
                    self.assertFalse(worker.settled)
                    self.assertFalse(worker.released)
                finally:
                    worker.attempt_dir.unlink()
                    displaced.rename(worker.attempt_dir)
                ack = worker.cancel(dict(owner, action="cancel"))
                self.assertEqual(ack["kind"], "cancelled")
                self.assertEqual(worker.release(dict(owner, action="release"))["kind"], "released")
                self.assertEqual((unrelated / "output.mp4").read_bytes(), b"other-video")

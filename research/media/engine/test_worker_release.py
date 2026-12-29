"""Comprueba el cierre de un hijo FFmpeg local sin depender de BrightScript."""

import os
from pathlib import Path
import shutil
import tempfile
import unittest

from linux_fixture_worker import FixtureWorker


@unittest.skipUnless(shutil.which("ffmpeg"), "Requires local FFmpeg")
class WorkerReleaseTest(unittest.TestCase):
    def test_cancel_reaps_child_and_release_removes_attempt_before_exit(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            owner = {"job_id": "fixture-job", "generation": 1}
            with FixtureWorker(root, dict(owner, action="start"), paced=True) as worker:
                self.assertIsNone(worker.child.poll())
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

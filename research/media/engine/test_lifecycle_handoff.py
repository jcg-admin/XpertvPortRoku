"""Prueba el adaptador real y un hijo FFmpeg en Linux, con insumos sintéticos."""

import os
from pathlib import Path
import tempfile
import unittest

from linux_fixture_worker import FileSession, FixtureWorker


class LifecycleHandoffTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.session = FileSession(Path(directory.name), os.environ["XPR_BRS"])

    def test_ready_requires_observed_avc_aac(self):
        start = self.session.step("start")["intent"]
        with FixtureWorker(self.session.root, start, paced=False) as worker:
            event = worker.finish()
            self.assertEqual(event["kind"], "ready")
            self.assertEqual(event["receipt"]["decoded_video_frames"], 20)
            self.assertTrue(self.session.event(event)["consumed"])
            self.assertEqual(self.session.state["phase"], "ready")
            release = self.session.step("release")["intent"]
            worker.release(release)
            self.assertFalse(worker.output.exists())

    def test_cancel_reaps_only_the_owned_ffmpeg(self):
        start = self.session.step("start")["intent"]
        with FixtureWorker(self.session.root, start, paced=True) as worker:
            self.assertIsNone(worker.child.poll())
            cancel = self.session.step("cancel")["intent"]
            with self.assertRaises(ValueError):
                worker.cancel(dict(cancel, generation=2))
            self.assertIsNone(worker.child.poll())
            retired = worker.cancel(cancel)
            self.assertEqual(retired["kind"], "cancelled")
            self.assertIsNotNone(worker.child.returncode)
            with self.assertRaises(ChildProcessError):
                os.waitpid(worker.child.pid, os.WNOHANG)
            self.assertFalse(worker.output.exists())
            self.assertFalse(self.session.event(dict(retired, kind="ready", progress=100))["consumed"])
            release = self.session.step("release")["intent"]
            worker.release(release)
            self.assertEqual(self.session.step("start")["intent"]["generation"], 2)

    def test_timeout_reaps_and_fails_without_artifact(self):
        start = self.session.step("start")["intent"]
        with FixtureWorker(self.session.root, start, paced=True) as worker:
            event = worker.finish(timeout=0.01)
            self.assertEqual(event["kind"], "failed")
            self.assertIsNotNone(worker.child.returncode)
            self.assertFalse(worker.output.exists())
            self.assertTrue(self.session.event(event)["consumed"])

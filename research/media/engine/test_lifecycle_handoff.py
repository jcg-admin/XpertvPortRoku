"""Prueba el adaptador real y un hijo FFmpeg en Linux, con insumos sintéticos."""

import os
from pathlib import Path
import tempfile
import time
import unittest
from unittest.mock import patch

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

    def test_failed_attempt_is_released_before_recovered_start(self):
        first = self.session.step("start")["intent"]
        with FixtureWorker(self.session.root, first, paced=True) as old:
            failure = old.finish(timeout=0.01)
            self.assertEqual(failure["kind"], "failed")
            self.assertTrue(self.session.event(failure)["consumed"])
            release, restart = self.session.step("recover")["intent"]
            self.assertEqual([release["generation"], restart["generation"]], [1, 2])
            ack = old.release(release)
            self.assertEqual((ack["kind"], ack["generation"]), ("released", 1))
            self.assertTrue(old.released)
            self.assertFalse(old.output.exists())
            # Doble negativo, no es un recibo real producido por el proceso fallido.
            self.assertFalse(self.session.event(dict(failure, kind="ready", progress=100))["consumed"])
            self.assertEqual(self.session.state["phase"], "running")
            with FixtureWorker(self.session.root, restart, paced=False, predecessor=old) as active:
                ready = active.finish()
                self.assertTrue(self.session.event(ready)["consumed"])
                self.assertEqual(self.session.state["phase"], "ready")
                active.release(self.session.step("release")["intent"])

    def test_recovery_cannot_start_without_retired_predecessor(self):
        first = self.session.step("start")["intent"]
        with FixtureWorker(self.session.root, first, paced=True) as old:
            self.assertTrue(self.session.event(old.finish(timeout=0.01))["consumed"])
            release, restart = self.session.step("recover")["intent"]
            with self.assertRaisesRegex(ValueError, "released predecessor"):
                FixtureWorker(self.session.root, restart, paced=False, predecessor=old)
            with self.assertRaisesRegex(ValueError, "released predecessor"):
                FixtureWorker(self.session.root, restart, paced=False)
            old.release(release)

    def test_attempt_never_adopts_preexisting_file_or_link(self):
        start = self.session.step("start")["intent"]
        entry = self.session.root / "attempt-1.mp4"
        target = self.session.root / "unrelated.mp4"
        for indirect in (False, True):
            with self.subTest(indirect=indirect):
                target.write_bytes(b"unrelated")
                if indirect:
                    entry.symlink_to(target)
                else:
                    entry.write_bytes(b"preexisting")
                with patch("linux_fixture_worker.subprocess.Popen") as spawn:
                    with self.assertRaises(FileExistsError):
                        FixtureWorker(self.session.root, start, paced=False)
                    spawn.assert_not_called()
                self.assertEqual(target.read_bytes(), b"unrelated")
                if indirect:
                    self.assertEqual(entry.readlink(), target)
                else:
                    self.assertEqual(entry.read_bytes(), b"preexisting")
                entry.unlink()

    def test_real_progress_is_owned_and_below_ready(self):
        start = self.session.step("start")["intent"]
        with FixtureWorker(self.session.root, start, paced=True) as worker:
            deadline = time.monotonic() + 5
            previous = 0
            while time.monotonic() < deadline:
                event = worker.progress()
                if event is None:
                    time.sleep(0.05)
                    continue
                self.assertGreater(event["progress"], previous)
                self.assertLess(event["progress"], 100)
                self.assertFalse(self.session.event(dict(event, generation=2))["consumed"])
                self.assertTrue(self.session.event(event)["consumed"])
                self.assertFalse(self.session.event(event)["consumed"])
                previous = event["progress"]
                if previous >= 2:
                    break
            self.assertGreaterEqual(previous, 2)
            self.assertEqual(self.session.state["phase"], "running")
            worker.cancel(self.session.step("cancel")["intent"])
            self.assertIsNone(worker.progress())

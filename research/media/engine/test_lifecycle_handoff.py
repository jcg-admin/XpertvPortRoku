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

    def test_release_acknowledgement_gates_next_job(self):
        start = self.session.step("start")["intent"]
        with FixtureWorker(self.session.root, start, paced=False) as worker:
            self.assertTrue(self.session.event(worker.finish())["consumed"])
            release = self.session.step("release")["intent"]
            self.assertEqual(self.session.state["phase"], "releasing")
            self.assertIsNone(self.session.step("start")["intent"])
            self.assertFalse(self.session.event(worker.event("released") | {"generation": 2})["consumed"])
            ack = worker.release(release)
            self.assertFalse(worker.attempt_dir.exists())
            self.assertTrue(self.session.event(ack)["consumed"])
            self.assertFalse(self.session.event(ack)["consumed"])
            self.assertEqual(self.session.step("start")["intent"]["generation"], 2)

    def test_release_failure_does_not_clear_owner(self):
        start = self.session.step("start")["intent"]
        with FixtureWorker(self.session.root, start, paced=False) as worker:
            self.assertTrue(self.session.event(worker.finish())["consumed"])
            intent = self.session.step("release")["intent"]
            residue = worker.attempt_dir / "unrecognized"
            residue.write_bytes(b"leave this resource alone")
            try:
                with self.assertRaises(OSError):
                    worker.release(intent)
                self.assertFalse(worker.released)
                self.assertTrue(residue.is_file())
                self.assertEqual(self.session.state["phase"], "releasing")
                self.assertIsNone(self.session.step("start")["intent"])
                self.assertIsNone(self.session.step("release")["intent"])
            finally:
                residue.unlink()
            self.assertTrue(self.session.event(worker.release(intent))["consumed"])
            self.assertFalse(worker.attempt_dir.exists())
            self.assertEqual(self.session.state["phase"], "idle")

    def test_cancel_acknowledgement_gates_resource_release(self):
        start = self.session.step("start")["intent"]
        with FixtureWorker(self.session.root, start, paced=True) as worker:
            intent = self.session.step("cancel")["intent"]
            self.assertEqual(self.session.state["phase"], "cancelling")
            self.assertIsNone(self.session.step("release")["intent"])
            self.assertFalse(self.session.event(worker.event("ready"))["consumed"])
            ack = worker.cancel(intent)
            self.assertTrue(self.session.event(ack)["consumed"])
            self.assertFalse(self.session.event(ack)["consumed"])
            release = self.session.step("release")["intent"]
            self.assertTrue(self.session.event(worker.release(release))["consumed"])

    def test_recovery_waits_for_owned_release_acknowledgement(self):
        start = self.session.step("start")["intent"]
        with FixtureWorker(self.session.root, start, paced=True) as worker:
            self.assertTrue(self.session.event(worker.finish(timeout=0.01))["consumed"])
            release = self.session.step("recover")["intent"]
            self.assertEqual(self.session.state["phase"], "recovering")
            self.assertEqual(release["action"], "release")
            self.assertIsNone(self.session.step("start")["intent"])
            self.assertFalse(self.session.event(worker.event("released") | {"job_id": "foreign"})["consumed"])
            ack = worker.release(release)
            self.assertFalse(worker.attempt_dir.exists())
            reply = self.session.event(ack)
            self.assertTrue(reply["consumed"])
            restart = reply["intent"]
            self.assertEqual(restart["action"], "recover-start")
            self.assertEqual(restart["generation"], 2)
            self.assertFalse(self.session.event(ack)["consumed"])
            with FixtureWorker(self.session.root, restart, paced=False, predecessor=worker) as active:
                self.assertTrue(self.session.event(active.finish())["consumed"])
                release = self.session.step("release")["intent"]
                self.assertTrue(self.session.event(active.release(release))["consumed"])

    def test_ready_requires_observed_avc_aac(self):
        start = self.session.step("start")["intent"]
        with FixtureWorker(self.session.root, start, paced=False) as worker:
            event = worker.finish()
            self.assertEqual(event["kind"], "ready")
            self.assertEqual(event["receipt"]["decoded_video_frames"], 20)
            self.assertTrue(self.session.event(event)["consumed"])
            self.assertEqual(self.session.state["phase"], "ready")
            release = self.session.step("release")["intent"]
            self.assertTrue(self.session.event(worker.release(release))["consumed"])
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
            self.assertTrue(self.session.event(retired)["consumed"])
            release = self.session.step("release")["intent"]
            self.assertTrue(self.session.event(worker.release(release))["consumed"])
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
            release = self.session.step("recover")["intent"]
            self.assertEqual(release["generation"], 1)
            ack = old.release(release)
            self.assertEqual((ack["kind"], ack["generation"]), ("released", 1))
            reply = self.session.event(ack)
            self.assertTrue(reply["consumed"])
            restart = reply["intent"]
            self.assertEqual(restart["generation"], 2)
            self.assertTrue(old.released)
            self.assertFalse(old.output.exists())
            # Doble negativo, no es un recibo real producido por el proceso fallido.
            self.assertFalse(self.session.event(dict(failure, kind="ready", progress=100))["consumed"])
            self.assertEqual(self.session.state["phase"], "running")
            with FixtureWorker(self.session.root, restart, paced=False, predecessor=old) as active:
                ready = active.finish()
                self.assertTrue(self.session.event(ready)["consumed"])
                self.assertEqual(self.session.state["phase"], "ready")
                ack = active.release(self.session.step("release")["intent"])
                self.assertTrue(self.session.event(ack)["consumed"])

    def test_recovery_cannot_start_without_retired_predecessor(self):
        first = self.session.step("start")["intent"]
        with FixtureWorker(self.session.root, first, paced=True) as old:
            self.assertTrue(self.session.event(old.finish(timeout=0.01))["consumed"])
            release = self.session.step("recover")["intent"]
            # Un ejecutor no debe confiar en una intención fabricada.
            restart = dict(release, action="recover-start", generation=2)
            with self.assertRaisesRegex(ValueError, "released predecessor"):
                FixtureWorker(self.session.root, restart, paced=False, predecessor=old)
            with self.assertRaisesRegex(ValueError, "released predecessor"):
                FixtureWorker(self.session.root, restart, paced=False)
            self.assertTrue(self.session.event(old.release(release))["consumed"])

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
            self.assertTrue(self.session.event(worker.cancel(self.session.step("cancel")["intent"]))["consumed"])
            self.assertIsNone(worker.progress())

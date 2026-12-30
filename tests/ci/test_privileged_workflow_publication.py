"""Pruebas del carril privilegiado; nunca se usa una credencial real."""

from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import Mock, patch

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "build/ci"))
import privileged_workflow_publication as publisher


class PrivilegedPublicationTest(unittest.TestCase):
    def setUp(self):
        self.oid = "a" * 40
        self.environment = {
            "GITHUB_REPOSITORY": publisher.REPOSITORY,
            "GITHUB_REF": publisher.CONTROLLER_REF,
            "GITHUB_EVENT_NAME": "push",
            "GITHUB_SHA": self.oid,
            "XPR_WORKFLOW_PUBLISHER_SHA": self.oid,
        }

    def test_context_requires_external_pin_and_trusted_push(self):
        self.assertEqual(publisher.validate_context(self.environment), self.oid)
        for change in ({"XPR_WORKFLOW_PUBLISHER_SHA": ""},
                       {"GITHUB_SHA": "b" * 40}, {"GITHUB_EVENT_NAME": "pull_request"},
                       {"GITHUB_REF": "refs/heads/intake/dot/resume-verified-source"},
                       {"GITHUB_REPOSITORY": "other/project"}):
            with self.subTest(change=change), self.assertRaises(ValueError):
                publisher.validate_context(self.environment | change)

    def test_missing_secret_or_mismatched_verified_head_denied_before_push(self):
        for secret, expected in (("", self.oid), ("synthetic", "b" * 40)):
            with self.subTest(secret=bool(secret), expected=expected), \
                    patch.object(publisher.subprocess, "run") as run, \
                    self.assertRaises(ValueError):
                publisher.publish(Path("."), Mock(), {}, self.oid, expected, secret)
            run.assert_not_called()

    def test_credential_not_embedded_and_dry_run_before_push(self):
        with TemporaryDirectory() as directory, \
                patch.object(publisher, "validate_target", return_value=publisher.ANCHOR), \
                patch.object(publisher, "verify_flow_range"), \
                patch.object(publisher, "remote_tip", side_effect=[
                    publisher.ZERO, publisher.ZERO, publisher.ANCHOR, self.oid]), \
                patch.object(publisher.subprocess, "run") as run:
            publisher.publish(Path(directory), Mock(), {"env": {}}, self.oid, self.oid, "synthetic-secret")
            dry, actual = [call.args[0] for call in run.call_args_list]
            self.assertIn("--dry-run", dry)
            self.assertNotIn("--dry-run", actual)
            self.assertNotIn("--force", actual)
            self.assertEqual(actual[-2:], ["origin", self.oid + ":" + publisher.TARGET])
            self.assertNotIn("synthetic-secret", " ".join(actual))
            self.assertEqual(run.call_args_list[1].kwargs["env"]["XPR_DOT_GIT_CI"], "synthetic-secret")
            self.assertFalse(Path(run.call_args_list[1].kwargs["env"]["GIT_ASKPASS"]).exists())

    def test_dry_run_rejection_stops_and_anchor_movement_stops(self):
        import subprocess
        for dry_run_fails in (True, False):
            with self.subTest(dry_run_fails=dry_run_fails), \
                    patch.object(publisher, "validate_target", return_value=publisher.ANCHOR), \
                    patch.object(publisher, "verify_flow_range"), \
                    patch.object(publisher, "remote_tip", side_effect=[
                        publisher.ZERO, publisher.ZERO, "b" * 40]), \
                    patch.object(publisher.subprocess, "run",
                                 side_effect=subprocess.CalledProcessError(1, "git") if dry_run_fails else None) as run:
                with self.assertRaises((ValueError, subprocess.CalledProcessError)):
                    publisher.publish(Path("."), Mock(), {"env": {}}, self.oid, self.oid, "synthetic")
            self.assertEqual(run.call_count, 1)
            self.assertIn("--dry-run", run.call_args.args[0])

    def test_askpass_refuses_other_repository_and_host(self):
        import subprocess
        with TemporaryDirectory() as directory:
            script = Path(directory) / "askpass"
            script.write_text(publisher.ASKPASS, encoding="utf-8")
            script.chmod(0o700)
            env = {"XPR_DOT_GIT_CI": "synthetic"}
            prompts = [
                ("Username for 'https://github.com/jcg-admin/XpertvPortRoku.git': ", b"x-access-token\n"),
                ("Password for 'https://x-access-token@github.com/jcg-admin/XpertvPortRoku.git': ", b"synthetic\n"),
                ("Password for 'https://x-access-token@github.com/other/repo.git': ", b""),
                ("Password for 'https://x-access-token@github.com.example.invalid/jcg-admin/XpertvPortRoku.git': ", b""),
            ]
            for prompt, expected in prompts:
                result = subprocess.run(["sh", str(script), prompt], env=env, capture_output=True)
                self.assertEqual(result.stdout, expected)
                self.assertEqual(result.returncode, 0 if expected else 1)

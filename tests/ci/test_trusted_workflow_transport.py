from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "build/ci"))
from reviewed_workflow_contract import TARGET, URL, ZERO
from trusted_workflow_transport import pre_push_hook, trusted_git_transport


class TrustedWorkflowTransportTest(unittest.TestCase):
    def test_hook_accepts_only_absent_exact_target(self):
        head = "1" * 40
        with TemporaryDirectory() as directory:
            hook = Path(directory) / "pre-push"
            hook.write_text(pre_push_hook(head))
            hook.chmod(0o700)
            valid = f"{head} {head} {TARGET} {ZERO}\n"
            def invoke(args, body):
                return subprocess.run([str(hook), *args], input=body, text=True,
                                      capture_output=True).returncode
            self.assertEqual(invoke([URL, URL], valid), 0)
            for args, body in (
                ([URL, URL], valid.replace(ZERO, "2" * 40)),
                ([URL, URL], valid.replace(head, "2" * 40)),
                ([URL, URL], valid.replace(TARGET, "refs/heads/develop")),
                (["other", URL], valid), ([URL, "other"], valid),
                ([URL, URL], valid + valid), ([URL, URL], ""),
            ):
                with self.subTest(args=args, body=body):
                    self.assertNotEqual(invoke(args, body), 0)

    def test_transport_only_exposes_secret_to_scoped_process(self):
        token = "synthetic_fixture_token"
        head = "1" * 40
        calls = []
        def fake_run(argv, **kwargs):
            calls.append((argv, kwargs))
            self.assertNotIn(token, " ".join(argv))
            self.assertEqual(kwargs["env"]["XPR_REVIEWED_WORKFLOW_TOKEN"], token)
            self.assertEqual(kwargs["env"]["GIT_CONFIG_NOSYSTEM"], "1")
            self.assertTrue(Path(kwargs["env"]["GIT_ASKPASS"]).is_file())
            hook = next(a.split("=", 1)[1] for a in argv if a.startswith("core.hooksPath="))
            self.assertTrue((Path(hook) / "pre-push").is_file())
            self.assertNotIn("--no-verify", argv)
            return subprocess.CompletedProcess(argv, 0, stdout=b"fixture", stderr=b"")
        with TemporaryDirectory() as directory:
            path = Path(directory)
            from reviewed_workflow_contract import publication_git_args, EXPERIMENT_BRANCH
            common, push, destination = publication_git_args(head)
            with trusted_git_transport(token, head, run=fake_run) as transport:
                transport(path, common + ["ls-remote", "--refs", URL, "refs/heads/" + EXPERIMENT_BRANCH, TARGET])
                transport(path, push + ["--dry-run"] + destination)
                with self.assertRaises(ValueError):
                    transport(path, push + ["--force"] + destination)
            self.assertEqual(len(calls), 2)
            self.assertFalse(Path(calls[0][1]["env"]["GIT_ASKPASS"]).exists())

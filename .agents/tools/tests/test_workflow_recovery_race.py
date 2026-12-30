"""Reproduce la exclusión de un destino concurrente del controlador congelado."""

import os
from pathlib import Path
import shlex
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import integrate_bundles_publish as dispatch
import workflow_recovery as recovery


def run_fixture_hook():
    """Usa el parser y el control de creación originales con historia sintética."""
    raw = sys.stdin.buffer.read()
    with Path(os.environ["FIXTURE_RECORDS"]).open("ab") as stream:
        stream.write(raw)
    # La genealogía de dos commits no representa el merge productivo revisado.
    # Se conservan el parser, clean_head, lectura real del destino y su OID.
    with patch.object(recovery, "validate_target", return_value=os.environ["FIXTURE_ANCHOR"]), \
            patch.object(recovery, "verify_flow_range"):
        try:
            dispatch.verify_pre_push(Path.cwd(), raw)
        except ValueError as error:
            print(str(error), file=sys.stderr)
            raise SystemExit(2) from None
    if os.environ.get("FIXTURE_RACE") == "after-advertisement":
        subprocess.run(["/usr/bin/git", "-C", os.environ["FIXTURE_REMOTE"], "update-ref",
                        recovery.TARGET, os.environ["FIXTURE_ANCHOR"]], check=True)


@unittest.skipUnless(sys.platform.startswith("linux"), "Linux local Git race qualification; NOT_RUN")
class WorkflowRecoveryRaceTest(unittest.TestCase):
    def test_concurrent_target_creation_is_never_replaced(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            source, remote, hooks = (root / name for name in ("source", "remote.git", "hooks"))
            for path in (source, remote, hooks):
                path.mkdir()
            records = root / "records"
            env = {
                "PATH": "/usr/bin:/bin", "HOME": str(root), "LC_ALL": "C",
                "GIT_CONFIG_GLOBAL": os.devnull, "GIT_CONFIG_NOSYSTEM": "1",
                "GIT_TERMINAL_PROMPT": "0", "GIT_ALLOW_PROTOCOL": "file",
                "XPR_BRANCH_FLOW": "workflow-recovery",
                "FIXTURE_REMOTE": str(remote), "FIXTURE_RECORDS": str(records),
            }

            def git(repo, *args, check=True, race=None):
                child_env = dict(env)
                if race:
                    child_env["FIXTURE_RACE"] = race
                return subprocess.run(["/usr/bin/git", "-C", str(repo), *args],
                                      env=child_env, check=check, capture_output=True)

            def tip(repo, ref):
                return git(repo, "rev-parse", ref).stdout.decode().strip()

            git(source, "init", "-q")
            git(remote, "init", "-q", "--bare")
            git(source, "config", "user.name", "Synthetic fixture")
            git(source, "config", "user.email", "fixture@example.invalid")
            git(source, "commit", "--allow-empty", "-qm", "Create synthetic anchor")
            anchor = tip(source, "HEAD")
            env["FIXTURE_ANCHOR"] = anchor
            git(source, "commit", "--allow-empty", "-qm", "Create synthetic candidate")
            head = tip(source, "HEAD")
            git(source, "remote", "add", "origin", str(remote))
            git(source, "push", "origin", f"{anchor}:{recovery.EXPERIMENT_REF}")
            hook = hooks / "pre-push"
            hook.write_text("#!/bin/sh\nexec " + shlex.quote(sys.executable) + " -B "
                            + shlex.quote(str(Path(__file__).resolve())) + " --fixture-hook\n")
            hook.chmod(0o700)
            git(source, "config", "core.hooksPath", str(hooks))
            destination = f"{head}:{recovery.TARGET}"
            expected_prefix = f"{head} {head} {recovery.TARGET} "

            git(source, "push", "--dry-run", "origin", destination)
            self.assertEqual(records.read_text().splitlines(), [expected_prefix + recovery.ZERO])
            # Otro actor crea un ancestro después de dry-run, antes del anuncio Git.
            git(remote, "update-ref", recovery.TARGET, anchor)
            result = git(source, "push", "origin", destination, check=False)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn(b"Recovery permits only the selected new work branch", result.stderr)
            self.assertEqual(tip(remote, recovery.TARGET), anchor)
            # Otro actor crea la referencia después de que el hook recibe ZERO.
            git(remote, "update-ref", "-d", recovery.TARGET)
            result = git(source, "push", "origin", destination, check=False, race="after-advertisement")
            self.assertNotEqual(result.returncode, 0)
            self.assertIn(b"reference already exists", result.stderr)
            self.assertEqual(tip(remote, recovery.TARGET), anchor)
            self.assertEqual(tip(remote, recovery.EXPERIMENT_REF), anchor)
            self.assertEqual(records.read_text().splitlines(),
                             [expected_prefix + recovery.ZERO, expected_prefix + anchor,
                              expected_prefix + recovery.ZERO])


if __name__ == "__main__" and sys.argv[1:] == ["--fixture-hook"]:
    run_fixture_hook()
elif __name__ == "__main__":
    unittest.main()

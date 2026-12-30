"""Verifica el alcance cerrado de recuperación de workflows y retiro."""

import sys
from hashlib import sha256
from tempfile import TemporaryDirectory
from pathlib import Path
import unittest
from unittest.mock import Mock, patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import workflow_recovery as recovery


class RecoveryTests(unittest.TestCase):
    def test_recovery_push_denies_other_branch_and_nonzero_destination(self):
        git = Mock()
        args = (Path("."), recovery.WORKFLOW.encode(), recovery.WORKFLOW.encode())
        with patch.object(recovery, "publication_commands", return_value=(git, {})):
            for ref, before in ((b"refs/heads/main", recovery.ZERO.encode()),
                                (recovery.TARGET.encode(), recovery.EXPERIMENT.encode())):
                with self.assertRaises(ValueError):
                    recovery.verify_recovery_push(*args, ref, before)
        git.assert_not_called()

    def test_merge_identity_requires_order_and_tree(self):
        merge, tree = "1" * 40, "2" * 40
        outputs = {
            ("cat-file", "-t", merge): "commit",
            ("cat-file", "-t", recovery.EXPERIMENT): "commit",
            ("merge-base", "--is-ancestor", recovery.EXPERIMENT, recovery.EXPERIMENT): "",
            ("rev-list", "--parents", "-n", "1", merge):
                f"{merge} {recovery.EXPERIMENT} {recovery.WORKFLOW}",
            ("rev-parse", merge + "^{tree}"): tree,
            ("merge-tree", "--write-tree", recovery.EXPERIMENT, recovery.WORKFLOW): tree,
            ("rev-list", "--parents", "-n", "1", recovery.WORKFLOW):
                f"{recovery.WORKFLOW} {recovery.ORIGINAL_FIRST} {recovery.ORIGINAL}",
            ("merge-base", "--is-ancestor", recovery.PREREQUISITE, recovery.WORKFLOW): "",
        }
        git = lambda *args: outputs[args]
        recovery.validate_merge(git, merge)
        for key, wrong in (
            (("rev-list", "--parents", "-n", "1", merge), f"{merge} {recovery.WORKFLOW} {recovery.EXPERIMENT}"),
            (("rev-parse", merge + "^{tree}"), "3" * 40),
            (("rev-list", "--parents", "-n", "1", recovery.WORKFLOW), f"{recovery.WORKFLOW} {recovery.EXPERIMENT}"),
        ):
            previous = outputs[key]
            outputs[key] = wrong
            with self.assertRaises(ValueError):
                recovery.validate_merge(git, merge)
            outputs[key] = previous

    def test_retirement_rejects_unique_and_changed_refs(self):
        item = recovery.RETIREMENTS[0]
        git = Mock()
        with patch.object(recovery, "remote_tip", side_effect=[item[1], item[3]]):
            self.assertEqual(recovery.validate_retirement(git, *item), "READY")
        git.assert_any_call("merge-base", "--is-ancestor", item[1], item[3])
        with patch.object(recovery, "remote_tip", return_value="f" * 40):
            with self.assertRaises(ValueError):
                recovery.validate_retirement(git, *item)
        for ref in ("refs/heads/develop", "refs/heads/intake/dot/resume-verified-source",
                    "refs/heads/intake/dot/resume-reviewed-payload"):
            with self.assertRaises(ValueError):
                recovery.validate_retirement(git, ref, *item[1:])

    def test_snapshot_refuses_tampering(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "fixture.bundle"
            source.write_bytes(b"objects")
            with patch.object(recovery, "BUNDLE_SHA256", sha256(b"objects").hexdigest()):
                recovery.snapshot_bundle(source, root / "copy")
                self.assertEqual((root / "copy").read_bytes(), b"objects")
                source.write_bytes(b"altered")
                with self.assertRaises(ValueError):
                    recovery.snapshot_bundle(source, root / "bad")

    def test_apply_dry_run_precedes_exact_push_and_readback(self):
        head = "1" * 40
        with patch.object(recovery, "validate_target", return_value=recovery.EXPERIMENT), patch.object(recovery, "verify_flow_range"), \
                patch.object(recovery, "remote_tip", side_effect=[
                    recovery.ZERO, recovery.ZERO, recovery.EXPERIMENT, head]), \
                patch.object(recovery.subprocess, "run") as run:
            recovery.apply(Path("."), Mock(), {"env": {}}, head)
        self.assertEqual(run.call_count, 2)
        dry, actual = [call.args[0] for call in run.call_args_list]
        self.assertIn("--dry-run", dry)
        self.assertNotIn("--dry-run", actual)
        self.assertNotIn("--force", actual)
        self.assertEqual(actual[-2:], ["origin", f"{head}:{recovery.TARGET}"])
        self.assertEqual(run.call_args_list[1].kwargs["env"]["XPR_BRANCH_FLOW"], "workflow-recovery")

    def test_dry_run_failure_prevents_actual_write(self):
        with patch.object(recovery, "validate_target", return_value=recovery.EXPERIMENT), patch.object(recovery, "verify_flow_range"), \
                patch.object(recovery, "remote_tip", return_value=recovery.ZERO), \
                patch.object(recovery.subprocess, "run",
                             side_effect=recovery.subprocess.CalledProcessError(1, "git")) as run:
            with self.assertRaises(recovery.subprocess.CalledProcessError):
                recovery.apply(Path("."), Mock(), {"env": {}}, "1" * 40)
        self.assertEqual(run.call_count, 1)

    def test_retirement_is_idempotent_if_destination_preserved_ancestry(self):
        item = recovery.RETIREMENTS[0]
        git = Mock()
        later = "e" * 40
        with patch.object(recovery, "remote_tip", side_effect=[recovery.ZERO, later]):
            self.assertEqual(recovery.validate_retirement(git, *item), "ALREADY_RETIRED")
        git.assert_any_call("merge-base", "--is-ancestor", item[3], later)
        git.assert_any_call("merge-base", "--is-ancestor", item[1], later)

    def test_only_append_only_document_resolution_is_admitted(self):
        self.assertEqual(recovery.merge_document(b"base\n", b"base\ncurrent\n",
                                                b"base\nrecovered\n"),
                         b"base\ncurrent\nrecovered\n")
        for current, recovered in ((b"edited", b"base\nrecovered"), (b"base\ncurrent", b"edited"),
                                   (b"base\ncurrent", b"base\ncurrent")):
            with self.subTest(current=current, recovered=recovered), self.assertRaises(ValueError):
                recovery.merge_document(b"base\n", current, recovered)

    def test_cold_rerun_fetches_existing_target_and_checks_advertised_oid(self):
        previous = "1" * 40
        anchor = recovery.EXPERIMENT
        for fetched in (previous, "2" * 40):
            with self.subTest(fetched=fetched):
                git = Mock()
                git.side_effect = lambda *args: (
                    next(fetch_heads) if args == ("rev-parse", "FETCH_HEAD")
                    else f"{recovery.WORKFLOW} {recovery.TARGET}"
                    if args[:2] == ("bundle", "list-heads") else "")
                fetch_heads = iter((anchor, fetched))
                with patch.object(recovery, "remote_tip", side_effect=[anchor, previous]), \
                        patch.object(recovery, "snapshot_bundle"), \
                        patch.object(recovery, "validate_anchor"), \
                        patch.object(recovery, "validate_original"), \
                        patch.object(recovery, "verify_flow_range"), \
                        patch.object(recovery, "validate_target", return_value=anchor) as validate:
                    if fetched == previous:
                        self.assertEqual(recovery.prepare(Path("."), git, {}, Path("/fixture.bundle"), anchor),
                                         previous)
                        validate.assert_called_once_with(git, previous, {})
                    else:
                        with self.assertRaisesRegex(ValueError, "target changed"):
                            recovery.prepare(Path("."), git, {}, Path("/fixture.bundle"), anchor)
                        validate.assert_not_called()
                git.assert_any_call("fetch", "--no-tags", "--no-recurse-submodules", "origin",
                                    recovery.TARGET)

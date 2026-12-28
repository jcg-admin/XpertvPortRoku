"""Prueba la restauración Windows sin solicitar PowerShell, npm ni red."""

import hashlib
import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch


TOOLS = Path(__file__).resolve().parents[2] / "build/toolchain"
sys.path.insert(0, str(TOOLS))
import restore_windows_node as restore
from intake_archives import PROFILES
from verify_archive import parse_manifest


class WindowsNodeRestoreTests(unittest.TestCase):
    def test_node_archive_has_explicit_independent_pin(self):
        name = "node-v22.16.0-win-x64.zip"
        self.assertEqual(PROFILES["windows-node-x64"], ((name, "sha256"),))
        self.assertEqual(parse_manifest(TOOLS / "node-windows.sha256", "sha256")[name],
                         "21c2d9735c80b8f86dab19305aa6a9f6f59bbc808f68de3eef09d5832e3bfbbd")

    def test_restores_both_lots_using_same_private_node_and_locked_versions(self):
        for lot, version, system, host_status in (
            ("brs", "0.45.0", "Linux", "NOT_RUN"),
            ("bsc", "0.73.9", "Windows", "COMPLETED"),
        ):
            with self.subTest(lot=lot), TemporaryDirectory(prefix="xpr Node ") as folder:
                root = Path(folder)
                home = root / "Node with spaces"
                npm = home / "node_modules/npm/bin/npm-cli.js"
                npm.parent.mkdir(parents=True)
                npm.touch()
                node = home / "node.exe"
                node.touch()
                cache = root / "offline cache"
                cache.mkdir()
                dest = root / "private restore"
                output = ["v22.16.0\n", "10.9.2\n", None, version + "\n"]
                with patch.dict("os.environ", {"NODE_OPTIONS": "--synthetic",
                                               "npm_config_registry": "https://not-used.invalid"}):
                    with patch("platform.system", return_value=system), patch(
                        "platform.machine", return_value="AMD64"
                    ), patch.object(restore.subprocess, "run", side_effect=[
                        subprocess.CompletedProcess([], 0, stdout) for stdout in output
                    ]) as command:
                        receipt = restore.restore_lot(lot, home, cache, dest)
                self.assertEqual(receipt["tool_version"], version)
                self.assertEqual(receipt["host_platform"], system)
                self.assertEqual(receipt["host_architecture"], "AMD64")
                self.assertEqual(receipt["windows_x64_restore"], host_status)
                self.assertEqual(receipt["product_qualification"], "NOT_RUN")
                self.assertEqual(receipt["activation"], "NOT_GRANTED")
                lock = (TOOLS / lot / "package-lock.json").read_bytes()
                self.assertEqual((dest / "package-lock.json").read_bytes(), lock)
                self.assertEqual(receipt["lock_sha256"], hashlib.sha256(lock).hexdigest())
                manifest = (TOOLS / lot / "package.json").read_bytes()
                self.assertEqual(receipt["package_manifest_sha256"], hashlib.sha256(manifest).hexdigest())
                self.assertEqual((dest / "package.json").read_bytes(), manifest)
                calls = command.call_args_list
                self.assertEqual(len(calls), 4)
                for call in calls:
                    self.assertEqual(call.args[0][0], str(node))
                    self.assertNotIn("NODE_OPTIONS", call.kwargs["env"])
                    self.assertNotIn("npm_config_registry", call.kwargs["env"])
                args = calls[2].args[0]
                self.assertEqual(args[:3], [str(node), str(npm), "ci"])
                self.assertIn("--offline", args)
                self.assertIn("--ignore-scripts", args)
                self.assertIn(str(cache), args)

    def test_inconsistent_manifests_fail_before_running_any_node_command(self):
        for case in ("root_dependencies", "direct_version"):
            with self.subTest(case=case), TemporaryDirectory() as folder:
                root = Path(folder)
                toolchain = root / "source inputs"
                lot = toolchain / "brs"
                lot.mkdir(parents=True)
                for name in ("package.json", "package-lock.json"):
                    (lot / name).write_bytes((TOOLS / "brs" / name).read_bytes())
                lock_path = lot / "package-lock.json"
                lock = json.loads(lock_path.read_bytes())
                if case == "root_dependencies":
                    lock["packages"][""]["dependencies"]["brs"] = "0.44.0"
                else:
                    lock["packages"]["node_modules/brs"]["version"] = "0.44.0"
                lock_path.write_text(json.dumps(lock), encoding="utf-8")
                home, cache, dest = self.synthetic_restore_paths(root)
                with patch.object(restore, "TOOLCHAIN", toolchain), patch.object(
                    restore.subprocess, "run", return_value=subprocess.CompletedProcess(
                        [], 0, "unexpected command\n")
                ) as command:
                    with self.assertRaisesRegex(ValueError, "inconsistent_node_lock"):
                        restore.restore_lot("brs", home, cache, dest)
                command.assert_not_called()
                self.assertFalse(dest.exists())

    @staticmethod
    def synthetic_restore_paths(root):
        home, cache, dest = root / "node", root / "cache", root / "output"
        npm = home / "node_modules/npm/bin/npm-cli.js"
        npm.parent.mkdir(parents=True)
        npm.touch()
        (home / "node.exe").touch()
        cache.mkdir()
        return home, cache, dest

    def test_changed_package_manifest_does_not_emit_receipt(self):
        with TemporaryDirectory() as folder:
            home, cache, dest = self.synthetic_restore_paths(Path(folder))

            def run_command(args, **options):
                if "ci" in args:
                    manifest = dest / "package.json"
                    manifest.write_bytes(manifest.read_bytes() + b" ")
                    stdout = None
                elif "npm-cli.js" in args[1]:
                    stdout = "10.9.2\n"
                elif args[1] == "--version":
                    stdout = "v22.16.0\n"
                else:
                    stdout = "0.45.0\n"
                return subprocess.CompletedProcess(args, 0, stdout)

            with patch.object(restore.subprocess, "run", side_effect=run_command) as command:
                with self.assertRaisesRegex(ValueError, "locked_inputs_changed"):
                    restore.restore_lot("brs", home, cache, dest)
            self.assertEqual(command.call_count, 3)
            self.assertFalse(dest.exists())

    def test_post_npm_commands_cannot_change_inputs_before_receipt(self):
        audit = {
            "status": "VERIFIED_BYTES_ONLY", "brs_version": "0.45.0",
            "fast_glob_version": "3.3.3", "component_processor_sha256": "a" * 64,
            "adapter_execution": "NOT_RUN",
        }
        for stage, name in (("version", "package.json"), ("audit", "package-lock.json")):
            with self.subTest(stage=stage), TemporaryDirectory() as folder:
                home, cache, dest = self.synthetic_restore_paths(Path(folder))
                responses = iter(("v22.16.0\n", "10.9.2\n", None, "0.45.0\n", json.dumps(audit)))

                def run_command(args, **options):
                    stdout = next(responses)
                    if (stage == "version" and stdout == "0.45.0\n"
                            or stage == "audit" and "--audit" in args):
                        target = dest / name
                        target.write_bytes(target.read_bytes() + b" ")
                    return subprocess.CompletedProcess(args, 0, stdout, "")

                with patch.object(restore.subprocess, "run", side_effect=run_command) as command:
                    with self.assertRaisesRegex(ValueError, "locked_inputs_changed"):
                        restore.restore_lot("brs", home, cache, dest, audit_scenegraph=stage == "audit")
                self.assertEqual(command.call_count, 4 if stage == "version" else 5)
                self.assertFalse(dest.exists())

    def test_restore_does_not_replace_receipt_created_by_external_command(self):
        with TemporaryDirectory() as folder:
            home, cache, dest = self.synthetic_restore_paths(Path(folder))
            responses = iter(("v22.16.0\n", "10.9.2\n", None, "0.45.0\n"))

            def run_command(args, **options):
                stdout = next(responses)
                if stdout == "0.45.0\n":
                    (dest / "restore-receipt.json").write_bytes(b"unadjudicated")
                return subprocess.CompletedProcess(args, 0, stdout, "")

            with patch.object(restore.subprocess, "run", side_effect=run_command):
                with self.assertRaises(FileExistsError):
                    restore.restore_lot("brs", home, cache, dest)
            self.assertFalse(dest.exists())

    def test_version_mismatch_does_not_create_destination(self):
        with TemporaryDirectory() as folder:
            root = Path(folder)
            home = root / "host"
            home.mkdir()
            (home / "node.exe").touch()
            npm = home / "node_modules/npm/bin/npm-cli.js"
            npm.parent.mkdir(parents=True)
            npm.touch()
            cache = root / "cache"
            cache.mkdir()
            dest = root / "out"
            with patch.object(restore.subprocess, "run", return_value=
                              subprocess.CompletedProcess([], 0, "v24.0.0\n")) as command:
                with self.assertRaisesRegex(ValueError, "unexpected_node_version"):
                    restore.restore_lot("bsc", home, cache, dest)
            command.assert_called_once()
            self.assertFalse(dest.exists())

    def test_opt_in_audit_is_recorded_or_rejected_before_receipt(self):
        audit = {"status": "VERIFIED_BYTES_ONLY", "brs_version": "0.45.0",
                 "fast_glob_version": "3.3.3", "component_processor_sha256": "a" * 64,
                 "adapter_execution": "NOT_RUN"}
        with TemporaryDirectory() as folder:
            root = Path(folder)
            home = root / "host"
            npm = home / "node_modules/npm/bin/npm-cli.js"
            npm.parent.mkdir(parents=True)
            npm.touch()
            (home / "node.exe").touch()
            cache = root / "cache"
            cache.mkdir()
            for name, report in (("valid", audit), ("invalid", {"status": "PASS"})):
                dest = root / name
                output = ["v22.16.0\n", "10.9.2\n", None, "0.45.0\n", restore.json.dumps(report)]
                with patch.object(restore.subprocess, "run", side_effect=[
                    subprocess.CompletedProcess([], 0, stdout, "") for stdout in output
                ]) as command:
                    if name == "valid":
                        receipt = restore.restore_lot("brs", home, cache, dest, audit_scenegraph=True)
                        self.assertEqual(receipt["scenegraph_adapter_inputs"], audit)
                        self.assertEqual(receipt["activation"], "NOT_GRANTED")
                        self.assertIn("--audit", command.call_args.args[0])
                    else:
                        with self.assertRaisesRegex(ValueError, "invalid_scenegraph_audit"):
                            restore.restore_lot("brs", home, cache, dest, audit_scenegraph=True)
                        self.assertFalse(dest.exists())

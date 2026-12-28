"""Controles portables del ejecutor; no sustituyen Windows."""

import json
from pathlib import Path
from types import SimpleNamespace
import subprocess
import tempfile
import unittest
from unittest.mock import patch

import media_executor as executor


class MediaExecutorTest(unittest.TestCase):
    def test_preparation_requires_exact_revision_and_records_proof(self):
        revision = "a" * 40
        manifest = b"synthetic manifest"
        with tempfile.TemporaryDirectory() as temporary:
            output = Path(temporary)
            source = output / "tree"
            git = output / "tools" / "git.exe"
            record = {"stages": {}}

            def compose(name, command, path, checkout, env, timeout):
                self.assertEqual(name, "source")
                self.assertIn(revision, command)
                self.assertIn("development", command)
                self.assertEqual(command[-1], str(source))
                self.assertEqual(env["PATH"], str(git.parent))
                source.mkdir(exist_ok=True)
                (source / "manifest").write_bytes(manifest)
                (path / "source-proof.json").write_text(json.dumps({
                    "source_revision": revision, "source_profile": "development",
                    "source_tree": "composed-roku", "native": "NOT_RUN",
                    "network": False, "package_generated": False,
                    "source_roots": ["xupertv-app/src", "xupertv-lib/src"],
                    "files": {"manifest": executor.digest(manifest)},
                }), encoding="utf-8")
                return {"status": "PASS"}

            with patch.object(executor, "capture", side_effect=compose):
                executor.prepare_source(SimpleNamespace(expected_revision=revision),
                                        str(git), record, output, {}, source)
            self.assertEqual(record["source_proof"]["file"], "source-proof.json")

            proof = output / "source-proof.json"
            invalid = json.loads(proof.read_text(encoding="utf-8"))
            invalid["source_revision"] = "b" * 40
            proof.write_text(json.dumps(invalid), encoding="utf-8")
            with patch.object(executor, "capture", return_value={"status": "PASS"}):
                with self.assertRaisesRegex(ValueError, "Unbound"):
                    executor.prepare_source(SimpleNamespace(expected_revision=revision),
                                            str(git), record, output, {}, source)

    def test_stage_persists_bytes_and_exit(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)
            with patch.object(executor.subprocess, "run", return_value=
                              subprocess.CompletedProcess(["node"], 7, b"out\r\n", b"err")):
                record = executor.capture("compiler", ["node"], directory, directory, {}, 1)
            self.assertEqual(record["exit_code"], 7)
            self.assertEqual(record["status"], "FAIL")
            self.assertEqual((directory / "compiler.stdout").read_bytes(), b"out\r\n")
            self.assertEqual((directory / "compiler.stderr").read_bytes(), b"err")

    def test_timeout_is_not_a_child_exit(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)
            error = subprocess.TimeoutExpired(["node"], 1, output=b"partial", stderr=b"warn")
            with patch.object(executor.subprocess, "run", side_effect=error):
                record = executor.capture("fixture", ["node"], directory, directory, {}, 1)
            self.assertIsNone(record["exit_code"])
            self.assertEqual(record["status"], "TIMEOUT")
            self.assertEqual((directory / "fixture.stdout").read_bytes(), b"partial")

    def test_rejects_relative_tool_path(self):
        with self.assertRaisesRegex(ValueError, "absolute"):
            executor.local_input(Path("node.exe"))

    def test_host_gate_starts_nothing(self):
        with patch.object(executor.sys, "platform", "linux"):
            with patch.object(executor, "capture") as capture:
                with self.assertRaisesRegex(ValueError, "Windows x64"):
                    executor.execute(None, {}, None)
                capture.assert_not_called()

    def test_zero_exit_with_stderr_fails(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)
            with patch.object(executor.subprocess, "run", return_value=
                              subprocess.CompletedProcess(["node"], 0, b"valid", b"warning")):
                record = executor.capture("compiler", ["node"], directory, directory, {}, 1)
            self.assertEqual(record["exit_code"], 0)
            self.assertNotEqual(record["status"], "PASS")

    def compiler_report(self):
        return dict(scope="bright_script_source_compile", compile="PASS", node="22.16.0",
                    brighterscript="0.73.9", package_generated=False, staging_written=False,
                    deploy=False, physical="NOT_RUN", compile_input_files=122,
                    compile_input_sha256="1" * 64,
                    compile_input_globs=["source/**/*.*", "components/**/*.*", "images/**/*.*",
                                         "locale/**/*", "manifest"],
                    compile_profile_sha256=executor.digest(
                        (executor.ROOT / "build/roku/compile-profile.json").read_bytes()),
                    lock_sha256=executor.digest(
                        (executor.ROOT / "build/toolchain/bsc/package-lock.json").read_bytes()))

    def test_structured_compiler_receipt_rejects_staging(self):
        report = self.compiler_report()
        self.assertTrue(executor.report_valid("compiler", report))
        report["staging_written"] = True
        self.assertFalse(executor.report_valid("compiler", report))

    def test_compiler_receipt_requires_bound_input_metadata(self):
        for key, bad in (("compile_input_files", True), ("compile_input_files", 0),
                         ("compile_input_sha256", "not-a-digest"), ("compile_input_globs", []),
                         ("compile_profile_sha256", "2" * 64), ("lock_sha256", "3" * 64)):
            with self.subTest(key=key, bad=bad):
                report = self.compiler_report()
                report[key] = bad
                self.assertFalse(executor.report_valid("compiler", report))
                del report[key]
                self.assertFalse(executor.report_valid("compiler", report))

    def test_media_pass_without_negative_controls_is_invalid(self):
        report = dict(scope="format_selection_and_real_loopback_decode", physical="NOT_RUN",
                      native_video_node="NOT_RUN", cases=[])
        self.assertFalse(executor.report_valid("direct_media", report))

    def test_checkout_config_replays_crlf_without_environment_injection(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)

            def run(command, **kwargs):
                env = kwargs["env"]
                self.assertNotIn("GIT_CONFIG_COUNT", env)
                self.assertNotIn("GIT_CONFIG_NOSYSTEM", env)
                self.assertNotIn("GIT_CONFIG_GLOBAL", env)
                active = {"core.autocrlf": b"true\n", "core.eol": b"crlf\n"}
                value = active.get(command[-1])
                return subprocess.CompletedProcess(command, 0 if value else 1, value or b"", b"")

            with patch.object(executor.subprocess, "run", side_effect=run):
                options = executor.checkout_options("git", directory, dict(
                    GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL="NUL"), {})
            self.assertEqual(options, ["-c", "core.autocrlf=true", "-c", "core.eol=crlf"])

    def test_invalid_receipt_has_actionable_reason(self):
        for payload, reason in (
            (b"\xff", "INVALID_ENCODING"),
            (b'{"compile":', "INVALID_JSON"),
            (b'{"compile":"PASS","compile":"PASS"}', "DUPLICATE_FIELD"),
            (b'{"compile":"PASS"}', "UNEXPECTED_REPORT"),
        ):
            with self.subTest(reason=reason):
                self.assertEqual(executor.report_problem("compiler", payload), reason)

    def test_existing_output_fails_without_traceback_or_overwrite(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)
            receipt = directory / "execution.json"
            receipt.write_bytes(b"previous evidence")
            result = subprocess.run(
                [executor.sys.executable, "-B", str(Path(executor.__file__)),
                 "--git", "git", "--node", "node", "--brs-entry", "brs.js",
                 "--bsc-root", "bsc", "--media-root", "media", "--media-manifest", "manifest",
                 "--output", temporary, "--approved-media-sha256", "0" * 64,
                 "--expected-revision", "0" * 40], capture_output=True, check=False, timeout=10)
            self.assertEqual(result.returncode, 2)
            self.assertIn(b"Output directory already exists", result.stderr)
            self.assertNotIn(b"Traceback", result.stderr)
            self.assertEqual(receipt.read_bytes(), b"previous evidence")

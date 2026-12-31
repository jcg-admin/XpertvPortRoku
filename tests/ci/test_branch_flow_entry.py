"""Ejercita la receta POSIX con dobles sin escribir en servidores."""

import os
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
import unittest

ROOT = Path(__file__).resolve().parents[2]
HEAD = "a" * 40
BASE = "b" * 40
PREVIOUS = "0" * 40


@unittest.skipUnless(shutil.which("sh") and os.name != "nt", "POSIX command fixture")
class BranchFlowEntryTest(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory(prefix="branch flow ")
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        for name in ("branch_flow.sh", "python_path.sh"):
            path = self.root / "build/ci" / name
            path.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / "build/ci" / name, path)
        helper = self.root / ".agents/tools/branch_flow.py"
        helper.parent.mkdir(parents=True)
        helper.write_text(
            "import os,sys\n"
            "with open(os.environ['TRACE'], 'a') as out: out.write(sys.argv[1]+'\\n')\n"
            f"if sys.argv[1]=='plan': print('{BASE} {PREVIOUS}')\n"
            "elif sys.argv[1]=='confirm': print(sys.argv[3])\n", encoding="utf-8")
        (self.root / "build/ci/verify.sh").write_bytes(
            b'#!/bin/sh\nprintf "verify %s\\n" "$1" >> "$TRACE"\n'
            b'exit "${VERIFY_STATUS:-0}"\n')
        self.bin = self.root / "bin"
        self.bin.mkdir()
        git = self.bin / "git"
        git.write_bytes(
            b'#!/bin/sh\nprintf "git %s | %s | %s\\n" "$*" '
            b'"$XPR_BRANCH_FLOW" "$XPR_FLOW_EXPECTED" >> "$TRACE"\n')
        git.chmod(0o755)
        self.trace = self.root / "trace"

    def run_flow(self, action, **environment):
        return subprocess.run(
            ["sh", "build/ci/branch_flow.sh", action, "develop", HEAD],
            cwd=self.root, capture_output=True, text=True, timeout=20,
            env={**os.environ, "PATH": str(self.bin) + os.pathsep + os.environ["PATH"],
                 "TRACE": str(self.trace), **environment},
        )

    def test_pr_merge_entry_delegates_without_git_push(self):
        args = ["sh", "build/ci/branch_flow.sh", "pr-merge", "feature/one",
                HEAD, BASE, "53", "quality", "12345"]
        environment = {**os.environ, "PATH": str(self.bin) + os.pathsep + os.environ["PATH"],
                       "TRACE": str(self.trace)}
        for suffix in ([], ["--apply"]):
            result = subprocess.run(args + suffix, cwd=self.root, capture_output=True,
                                    text=True, timeout=20, env=environment)
            self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.trace.read_text(), "pr-merge\npr-merge\n")
        result = subprocess.run(args + ["--wrong"], cwd=self.root, capture_output=True,
                                text=True, timeout=20, env=environment)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(self.trace.read_text(), "pr-merge\npr-merge\n")

    def test_plan_does_not_push(self):
        result = self.run_flow("plan")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.trace.read_text(), "plan\n")

    def test_apply_verifies_before_single_exact_push_and_confirmation(self):
        result = self.run_flow("apply")
        self.assertEqual(result.returncode, 0, result.stderr)
        lines = self.trace.read_text().splitlines()
        self.assertEqual(lines[:2], ["plan", f"verify {BASE}"])
        self.assertIn(f"push --porcelain origin {HEAD}:refs/heads/develop", lines[2])
        self.assertIn(f"| apply | {PREVIOUS}", lines[2])
        self.assertNotIn("force", lines[2])
        self.assertEqual(lines[3:], ["confirm"])

    def test_transport_probe_dry_runs_without_publishing(self):
        result = self.run_flow("check-transport")
        self.assertEqual(result.returncode, 0, result.stderr)
        lines = self.trace.read_text().splitlines()
        self.assertEqual(lines[0], "plan")
        self.assertEqual(len(lines), 2)
        self.assertIn(f"push --dry-run --porcelain origin {HEAD}:refs/heads/develop", lines[1])
        self.assertIn(f"| apply | {PREVIOUS}", lines[1])
        self.assertIn("TRANSPORT_DRY_RUN_PASS", result.stdout)
        self.assertNotIn("PUBLISHED", result.stdout)

    def test_transport_plan_failure_does_not_disclose_helper_output(self):
        helper = self.root / ".agents/tools/branch_flow.py"
        helper.write_text('import sys\nprint("sensitive plan diagnostic", file=sys.stderr)\nsys.exit(23)\n')
        result = self.run_flow("check-transport")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("TRANSPORT_UNVERIFIED", result.stderr)
        self.assertNotIn("sensitive plan diagnostic", result.stdout + result.stderr)
        self.assertFalse(self.trace.exists())

    def test_transport_failure_does_not_disclose_git_output_or_confirm(self):
        git = self.bin / "git"
        git.write_text('#!/bin/sh\nprintf "sensitive diagnostic\\n" >&2\nexit 128\n')
        result = self.run_flow("check-transport")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("TRANSPORT_UNVERIFIED", result.stderr)
        self.assertNotIn("sensitive diagnostic", result.stdout + result.stderr)
        self.assertEqual(self.trace.read_text(), "plan\n")

    def test_failed_verification_never_pushes(self):
        result = self.run_flow("apply", VERIFY_STATUS="17")
        self.assertEqual(result.returncode, 17, result.stderr)
        self.assertEqual(self.trace.read_text().splitlines(), ["plan", f"verify {BASE}"])

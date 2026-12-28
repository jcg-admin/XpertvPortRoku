"""Prueba el despacho hacia las puertas Roku, sin construir paquetes."""

import json
import os
from pathlib import Path, PureWindowsPath
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest


SCRIPT = Path(__file__).resolve().parents[2] / "build/ci/lab.sh"
REVISION = "a" * 40
DIGEST = "b" * 64


@unittest.skipUnless(shutil.which("sh"), "Requires a POSIX shell")
class PrivateLabTests(unittest.TestCase):
    def setUp(self):
        temporary = TemporaryDirectory(prefix="xpr lab ")
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        self.repo = self.root / "checkout with spaces"
        self.custody = self.root / "private custody"
        self.custody.mkdir()
        (self.repo / "build/ci").mkdir(parents=True)
        (self.repo / "build/roku").mkdir()
        self.script = self.repo / "build/ci/lab.sh"
        if SCRIPT.is_file():
            shutil.copyfile(SCRIPT, self.script)
            helper = SCRIPT.with_name("python_path.sh")
            shutil.copyfile(helper, self.script.with_name(helper.name))
        self.out = self.custody / "XuperTV-Roku-2.0.57.zip"
        self.evidence = self.custody / "gate evidence.json"
        self.contract = self.custody / "construction contract.json"
        self.evidence.touch()
        self.contract.touch()
        self.trace = self.root / "calls.txt"
        self.argv_trace = self.root / "argv.txt"
        self.python = self.root / "python fixture"
        self.python.write_text(
            '#!/bin/sh\nprintf "%s\\n" "${7-}" >> "$TRACE"\n'
            'printf "%s\\n" "$2" "$3" >> "$ARGV_TRACE"\n'
            '[ "${FAIL_LAB-}" != yes ] || { printf \'{"admitted":false}\\n\'; exit 8; }\n'
            'printf \'{"admitted":true}\\n\'\n', encoding="utf-8", newline="\n")
        self.python.chmod(0o755)
        (self.repo / "build/roku/plan_package.sh").write_text(
            '#!/bin/sh\nprintf "%s\\n" "$1" >> "$TRACE"\n'
            'if [ "$1" = package ]; then printf "%s\\n" "$3" "$4" "$6" >> "$ARGV_TRACE"; fi\n'
            '[ "${FAIL_PACKAGING-}" != yes ] || { printf \'{"admitted":false}\\n\'; exit 7; }\n'
            'if [ "$1" = package ]; then printf \'{"fake_recipe":true}\\n\';\n'
            'else printf \'{"admitted":true}\\n\'; fi\n', encoding="utf-8", newline="\n")

    def invoke(self, output=None, evidence=None, contract=None, **changes):
        env = {key: value for key, value in os.environ.items()
               if key != "XPR_EXECUTION_LANE"}
        env.update(PYTHON=str(self.python), TRACE=str(self.trace),
                   ARGV_TRACE=str(self.argv_trace), XPR_EXECUTION_LANE="private")
        env.update(changes)
        return subprocess.run(
            ["sh", self.script.as_posix(), REVISION, evidence or self.evidence, contract or self.contract, DIGEST,
             self.out if output is None else output],
            cwd=self.root, env=env, capture_output=True, timeout=10,
        )

    def test_delegates_only_after_both_existing_gates_pass(self):
        result = self.invoke()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(json.loads(result.stdout), {"fake_recipe": True})
        self.assertEqual(self.trace.read_text().splitlines(),
                         ["check-authority", "supervised_lab", "package"])
        self.assertFalse(self.out.exists())

    def test_denials_preserve_gate_status_and_never_call_package(self):
        for env, expected, calls in (
            ({"FAIL_PACKAGING": "yes"}, 7, ["check-authority"]),
            ({"FAIL_LAB": "yes"}, 8, ["check-authority", "supervised_lab"]),
        ):
            with self.subTest(env=env):
                result = self.invoke(**env)
                self.assertEqual(result.returncode, expected, result.stderr)
                self.assertEqual(json.loads(result.stdout), {"admitted": False})
                self.assertEqual(self.trace.read_text().splitlines(), calls)
                self.trace.unlink()

    def test_refuses_non_private_lanes_and_checkout_custody_before_gate(self):
        for output, env, reason in (
            (self.out, {"XPR_EXECUTION_LANE": "public"}, b"private execution lane"),
            (self.out, {"XPR_EXECUTION_LANE": ""}, b"private execution lane"),
            (self.repo / "inside.zip", {}, b"outside the checkout"),
            ("relative.zip", {}, b"Usage:"),
        ):
            with self.subTest(output=output, env=env):
                result = self.invoke(output, **env)
                self.assertEqual(result.returncode, 2)
                self.assertIn(reason, result.stderr)
                self.assertFalse(self.trace.exists())

    def test_refuses_existing_output_and_resolves_indirect_checkout_parent(self):
        self.out.write_bytes(b"previous custody")
        result = self.invoke()
        self.assertEqual(result.returncode, 2)
        self.assertIn(b"new private LAB output path", result.stderr)
        self.assertEqual(self.out.read_bytes(), b"previous custody")
        indirect = self.custody / ".." / self.repo.name / "inside.zip"
        result = self.invoke(indirect)
        self.assertEqual(result.returncode, 2)
        self.assertIn(b"outside the checkout", result.stderr)
        self.assertFalse(self.trace.exists())

    def test_refuses_symbolic_alias_to_checkout(self):
        alias = self.root / "indirect checkout"
        try:
            alias.symlink_to(self.repo, target_is_directory=True)
        except OSError:
            self.skipTest("Symbolic link creation not permitted; the indirect parent test still runs")
        result = self.invoke(alias / "inside.zip")
        self.assertEqual(result.returncode, 2)
        self.assertIn(b"outside the checkout", result.stderr)
        self.assertFalse(self.trace.exists())

    def windows_model(self):
        tools = self.root / "fake Git Bash tools"
        tools.mkdir()
        (tools / "uname").write_text("#!/bin/sh\nprintf MINGW64_NT\n", encoding="utf-8")
        (tools / "cygpath").write_text(
            f"#!{sys.executable}\n"
            "from pathlib import PureWindowsPath, Path\n"
            "import os,sys\n"
            "mode, marker, arg = sys.argv[1:]\n"
            "assert marker == '--'\n"
            "root = Path(os.environ['MODEL_ROOT'])\n"
            "if arg.startswith(('D:', 'd:')):\n"
            "    path = root.joinpath(*PureWindowsPath(arg).parts[1:])\n"
            "else:\n"
            "    path = Path(arg).absolute()\n"
            "print(path.as_posix() if mode == '-au' else 'D:/' + path.relative_to(root).as_posix())\n",
            encoding="utf-8",
        )
        for tool in tools.iterdir():
            tool.chmod(0o755)
        return dict(PATH=str(tools) + os.pathsep + os.environ["PATH"], MODEL_ROOT=str(self.root))

    def windows_fixture_path(self, path):
        if os.name == "nt":
            return PureWindowsPath(path)
        return PureWindowsPath("D:/") / path.relative_to(self.root).as_posix()

    def windows_test_environment(self):
        if os.name == "nt":
            return {}
        return self.windows_model()

    def test_git_bash_native_paths_preserve_arguments_and_gate_codes(self):
        env = self.windows_test_environment()
        env["PYTHON"] = str(self.windows_fixture_path(self.python))
        evidence = self.windows_fixture_path(self.evidence)
        contract = self.windows_fixture_path(self.contract)
        destination = self.windows_fixture_path(self.out)
        posix_output = self.out
        if os.name == "nt":
            posix_output = subprocess.check_output(
                ["cygpath", "-au", "--", str(destination)], text=True
            ).strip()
        for output in (str(destination), destination.as_posix(), posix_output):
            with self.subTest(output=output):
                result = self.invoke(output, evidence=str(evidence), contract=str(contract), **env)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(self.trace.read_text().splitlines(),
                                 ["check-authority", "supervised_lab", "package"])
                expected = [
                    self.windows_fixture_path(self.repo / "build/roku/verify_qualification_gate.py"),
                    evidence, evidence, contract, destination,
                ]
                received = self.argv_trace.read_text().splitlines()
                self.assertTrue(all("/" in item and "\\" not in item for item in received))
                self.assertEqual([PureWindowsPath(item) for item in received], expected)
                self.trace.unlink()
                self.argv_trace.unlink()
        for key, code, stages in (("FAIL_PACKAGING", 7, ["check-authority"]),
                                  ("FAIL_LAB", 8, ["check-authority", "supervised_lab"])):
            result = self.invoke(str(destination), evidence=str(evidence), contract=str(contract),
                                 **env, **{key: "yes"})
            self.assertEqual(result.returncode, code, result.stderr)
            self.assertEqual(self.trace.read_text().splitlines(), stages)
            self.trace.unlink()

    def test_git_bash_refuses_unsafe_paths_before_gate(self):
        env = self.windows_test_environment()
        drive = self.windows_fixture_path(self.out).drive
        for output, reason in (
            (drive + "relative.zip", "Usage:"),
            (r"\\server\share\lab.zip", "Usage:"),
            (str(self.windows_fixture_path(self.repo / "inside.zip")), "outside the checkout"),
            (str(self.windows_fixture_path(self.custody)) + "\\", "Usage:"),
        ):
            with self.subTest(output=output):
                result = self.invoke(output, **env)
                self.assertEqual(result.returncode, 2)
                self.assertIn(reason.encode(), result.stderr)
                self.assertFalse(self.trace.exists())

    def test_git_bash_rejects_drive_relative_or_unc_documents(self):
        env = self.windows_test_environment()
        output = str(self.windows_fixture_path(self.out))
        drive = self.windows_fixture_path(self.out).drive
        cases = (("evidence", drive + "gate.json", b"evidence path"),
                 ("contract", r"\\server\share\contract.json", b"authorization path"))
        for field, value, message in cases:
            with self.subTest(field=field):
                result = self.invoke(output, **{field: value}, **env)
                self.assertEqual(result.returncode, 2)
                self.assertIn(message, result.stderr)
                self.assertFalse(self.trace.exists())

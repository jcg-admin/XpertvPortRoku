"""Prueba el despacho hacia las puertas Roku, sin construir paquetes."""

import json
import os
from pathlib import Path
import shutil
import subprocess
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
        self.out = self.custody / "XuperTV-Roku-2.0.57.zip"
        self.evidence = self.custody / "gate evidence.json"
        self.contract = self.custody / "construction contract.json"
        self.evidence.touch()
        self.contract.touch()
        self.trace = self.root / "calls.txt"
        self.python = self.root / "python fixture"
        self.python.write_text(
            '#!/bin/sh\nprintf "%s\\n" "${7-}" >> "$TRACE"\n'
            '[ "${FAIL_LAB-}" != yes ] || { printf \'{"admitted":false}\\n\'; exit 8; }\n'
            'printf \'{"admitted":true}\\n\'\n', encoding="utf-8", newline="\n")
        self.python.chmod(0o755)
        (self.repo / "build/roku/plan_package.sh").write_text(
            '#!/bin/sh\nprintf "%s\\n" "$1" >> "$TRACE"\n'
            '[ "${FAIL_PACKAGING-}" != yes ] || { printf \'{"admitted":false}\\n\'; exit 7; }\n'
            'if [ "$1" = package ]; then printf \'{"fake_recipe":true}\\n\';\n'
            'else printf \'{"admitted":true}\\n\'; fi\n', encoding="utf-8", newline="\n")

    def invoke(self, output=None, **changes):
        env = {key: value for key, value in os.environ.items()
               if key != "XPR_EXECUTION_LANE"}
        env.update(PYTHON=str(self.python), TRACE=str(self.trace), XPR_EXECUTION_LANE="private")
        env.update(changes)
        return subprocess.run(
            ["sh", self.script, REVISION, self.evidence, self.contract, DIGEST,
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
        for output, env in ((self.out, {"XPR_EXECUTION_LANE": "public"}),
                            (self.out, {"XPR_EXECUTION_LANE": ""}),
                            (self.repo / "inside.zip", {}),
                            ("relative.zip", {})):
            with self.subTest(output=output, env=env):
                result = self.invoke(output, **env)
                self.assertEqual(result.returncode, 2)
                self.assertFalse(self.trace.exists())

    def test_refuses_existing_output_and_indirect_checkout_parent(self):
        self.out.write_bytes(b"previous custody")
        self.assertEqual(self.invoke().returncode, 2)
        self.assertEqual(self.out.read_bytes(), b"previous custody")
        alias = self.root / "indirect checkout"
        try:
            alias.symlink_to(self.repo, target_is_directory=True)
        except OSError:
            self.skipTest("Symbolic links unavailable")
        self.assertEqual(self.invoke(alias / "inside.zip").returncode, 2)
        self.assertFalse(self.trace.exists())

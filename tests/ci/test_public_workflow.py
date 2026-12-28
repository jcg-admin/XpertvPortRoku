"""Prueba el bloque POSIX de selección de fuentes sin ejecutar GitHub Actions."""

import os
from pathlib import Path
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory
import textwrap
import unittest


ROOT = Path(__file__).resolve().parents[2]
WORKFLOW = ROOT / ".github/workflows/verify.yml"
PUSH = "a" * 40
BASE = "b" * 40
HEAD = "c" * 40


@unittest.skipUnless(shutil.which("sh"), "Requires a POSIX shell")
class PublicWorkflowTest(unittest.TestCase):
    def setUp(self):
        workflow = WORKFLOW.read_text(encoding="utf-8")
        selection = re.search(
            r"^      - name: Select exact sources\n(?P<step>.*?)(?=^      - |\Z)",
            workflow, re.MULTILINE | re.DOTALL,
        )
        self.assertIsNotNone(selection, "Source guard must run before checkout")
        checkout = workflow.index("      - uses: actions/checkout@")
        lint = workflow.index("      - name: Check POSIX shell")
        self.assertLess(selection.start(), checkout)
        self.assertLess(checkout, lint)
        self.assertIn("id: source", selection["step"])
        self.assertIn("ref: ${{ steps.source.outputs.commit }}", workflow[checkout:lint])
        before, separator, script = selection["step"].partition("        run: |\n")
        self.assertTrue(separator)
        self.assertIn("REVIEW_BASE: ${{ github.event.pull_request.base.sha }}", before)
        self.assertIn("REVIEW_HEAD: ${{ github.event.pull_request.head.sha }}", before)
        self.script = textwrap.dedent(script)

    def run_selector(self, event, push=PUSH, base=BASE, head=HEAD):
        with TemporaryDirectory(prefix="workflow source fixture ") as directory:
            output = Path(directory) / "workflow output"
            result = subprocess.run(
                ["sh", "-c", self.script], cwd=directory,
                env=dict(os.environ, SOURCE_EVENT=event, PUSH_HEAD=push, REVIEW_BASE=base,
                         REVIEW_HEAD=head, GITHUB_OUTPUT=str(output)),
                capture_output=True, text=True, timeout=10,
            )
            selected = output.read_text() if output.exists() else ""
            return result, selected

    def test_push_keeps_the_event_commit(self):
        result, selected = self.run_selector("push", base="", head="")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(selected, f"commit={PUSH}\n")

    def test_review_selects_the_exact_authoring_head_not_platform_merge(self):
        result, selected = self.run_selector("pull_request")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(selected, f"commit={HEAD}\n")

    def test_review_rejects_missing_or_invalid_event_ids_without_checkout_output(self):
        for base, head in (("", HEAD), (BASE, ""), (BASE[:-1], HEAD),
                           (BASE, "ABC" + HEAD[3:]), (BASE, HEAD + "\n"),
                           ("0" * 40, HEAD), (BASE, "0" * 40)):
            with self.subTest(base=base, head=head):
                result, selected = self.run_selector("pull_request", base=base, head=head)
                self.assertNotEqual(result.returncode, 0)
                self.assertEqual(selected, "")
                self.assertIn("Expected exact pull request base and head", result.stderr)

    def test_push_rejects_zero_head_without_checkout_output(self):
        result, selected = self.run_selector("push", push="0" * 40)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(selected, "")

    def test_unknown_event_is_rejected_without_checkout_output(self):
        result, selected = self.run_selector("unexpected")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(selected, "")

"""Comprueba el contrato hospedado y su guarda POSIX sin publicar archivos."""

import os
from pathlib import Path
import re
import subprocess
import tempfile
import textwrap
import unittest


ROOT = Path(__file__).resolve().parents[2]
WORKFLOW = ROOT / ".github/workflows/media-experiment.yml"
BASE, HEAD = "a" * 40, "b" * 40


class MediaExperimentWorkflowTests(unittest.TestCase):
    def setUp(self):
        self.workflow = WORKFLOW.read_text(encoding="utf-8")

    def test_only_experimental_prs_receive_read_only_verification(self):
        self.assertIn("  pull_request:\n    branches: [feature/experimental-media-engine]",
                      self.workflow)
        self.assertNotIn("pull_request_target", self.workflow)
        self.assertNotRegex(self.workflow, r"(?m)^  (push|workflow_dispatch):")
        self.assertIn("permissions:\n  contents: read", self.workflow)
        self.assertIn("persist-credentials: false", self.workflow)
        self.assertIn("runs-on: ubuntu-24.04", self.workflow)
        self.assertNotRegex(self.workflow, r"(?i)(secrets\.|id-token:|:\s*write\b|upload-artifact|git push)")
        self.assertIn("github.repository == 'jcg-admin/XpertvPortRoku'", self.workflow)
        self.assertIn("!github.event.repository.private", self.workflow)

    def test_checkout_uses_pr_head_and_passes_exact_ids(self):
        self.assertIn("ref: ${{ steps.source.outputs.commit }}", self.workflow)
        self.assertIn("fetch-depth: 0", self.workflow)
        self.assertIn("REVIEW_BASE: ${{ github.event.pull_request.base.sha }}", self.workflow)
        self.assertIn("REVIEW_HEAD: ${{ github.event.pull_request.head.sha }}", self.workflow)
        self.assertIn('sh build/ci/media_experiment_ci.sh "$REVIEW_BASE" "$REVIEW_HEAD" --restore',
                      self.workflow)
        self.assertIn("node-version: '22.16.0'", self.workflow)
        for action in re.findall(r"uses: ([^\n]+)", self.workflow):
            self.assertRegex(action, r"@\w{40}\s+# ")

    def select(self, base=BASE, head=HEAD):
        selection = re.search(r"^      - name: Select exact experimental sources\n(.*?)(?=^      - |\Z)",
                              self.workflow, re.M | re.S)
        self.assertIsNotNone(selection)
        self.assertLess(selection.start(), self.workflow.index("      - uses: actions/checkout@"))
        script = textwrap.dedent(selection[1].split("        run: |\n", 1)[1])
        with tempfile.TemporaryDirectory() as scratch:
            output = Path(scratch) / "github-output"
            result = subprocess.run(["sh", "-c", script], capture_output=True, text=True,
                                    env=dict(os.environ, REVIEW_BASE=base, REVIEW_HEAD=head,
                                             GITHUB_OUTPUT=str(output)), timeout=10)
            selected = output.read_text() if output.exists() else ""
        return result, selected

    def test_source_selection_and_invalid_id_rejection(self):
        result, selected = self.select()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(selected, f"commit={HEAD}\n")
        for base, head in (("", HEAD), (BASE, ""), (BASE[:-1], HEAD),
                           (BASE, "0" * 40), (BASE, HEAD.upper() + "\n"),
                           ("0" * 40, HEAD)):
            with self.subTest(base=base, head=head):
                result, selected = self.select(base, head)
                self.assertNotEqual(result.returncode, 0)
                self.assertEqual(selected, "")

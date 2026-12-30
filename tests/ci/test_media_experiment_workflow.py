"""Comprueba el contrato hospedado y su guarda POSIX sin publicar archivos."""

import os
from pathlib import Path
import re
import subprocess
import sys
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

    def hosted_media_preparation_script(self):
        self.assertLess(self.workflow.index("      - name: Prepare hosted experimental media tools"),
                        self.workflow.index("      - name: Verify exact experimental head"))
        text = re.search(
            r"^      - name: Prepare hosted experimental media tools\n(.*?)(?=^      - |\Z)",
            self.workflow, re.M | re.S,
        )
        self.assertIsNotNone(text)
        return textwrap.dedent(text[1].split("        run: |\n", 1)[1])

    def test_hosted_media_tools_are_prepared_before_verification(self):
        script = self.hosted_media_preparation_script()
        self.assertIn("command -v ffmpeg", script)
        self.assertIn("command -v ffprobe", script)
        self.assertIn("sudo -n apt-get update", script)
        self.assertIn("apt-get install -y --no-install-recommends ffmpeg", script)
        self.assertIn("for tool in node npm ffmpeg ffprobe", script)
        self.assertIn("Missing hosted experimental tool:", script)
        self.assertIn("exit 127", script)

    @unittest.skipUnless(sys.platform == "linux", "Requires Linux POSIX fixtures")
    def test_hosted_media_tools_installation_and_failure(self):
        script = self.hosted_media_preparation_script()
        with tempfile.TemporaryDirectory() as scratch:
            root = Path(scratch)
            trace = root / "trace"
            def executable(name, body):
                path = root / name
                path.write_text("#!/bin/sh\n" + body, encoding="utf-8")
                path.chmod(0o755)

            for name in ("node", "npm", "ffmpeg", "ffprobe"):
                executable(name, "exit 0\n")
            executable("sudo", """set -eu
printf '%s\\n' "$*" >> "$TRACE"
case "$*" in
    *'apt-get update') exit 0 ;;
    *'apt-get install'*)
        [ "${INSTALL_FAIL:-0}" = 0 ] || exit 7
        printf '#!/bin/sh\\nexit 0\\n' > "$PATH/ffprobe"
        /bin/chmod +x "$PATH/ffprobe"
        ;;
    *) exit 9 ;;
esac
""")
            def run(**env):
                return subprocess.run(
                    ["/bin/sh", "-c", script], capture_output=True, text=True,
                    env=dict(os.environ, PATH=str(root), TRACE=str(trace), **env),
                    timeout=10,
                )

            result = run()
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertFalse(trace.exists())
            (root / "ffprobe").unlink()
            result = run(INSTALL_FAIL="1")
            self.assertEqual(result.returncode, 7, result.stderr)
            self.assertFalse((root / "ffprobe").exists())
            result = run()
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertTrue((root / "ffprobe").exists())
            self.assertIn("apt-get install -y --no-install-recommends ffmpeg", trace.read_text())
            (root / "node").unlink()
            result = run()
            self.assertEqual(result.returncode, 127, result.stderr)
            self.assertIn("Missing hosted experimental tool: node", result.stderr)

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

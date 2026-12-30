"""No permitir que workflows ordinarios reciban el secreto privilegiado."""

import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
WORKFLOW = ROOT / ".github/workflows/dot-workflow-publication.yml"


class PrivilegedWorkflowDefinitionTests(unittest.TestCase):
    def test_secret_is_confined_to_protected_stage(self):
        text = WORKFLOW.read_text(encoding="utf-8")
        verify, stage = text.split("\n  stage:", 1)
        self.assertIn("branches: [ci/workflow-publication]", verify)
        self.assertIn("Require externally reviewed controller", verify)
        self.assertIn("exit 2", verify)
        self.assertNotIn("secrets.", verify)
        self.assertIn("needs: verify", stage)
        self.assertIn("environment: workflow-publication", stage)
        self.assertIn("XPR_DOT_GIT_CI: ${{ secrets.XPR_DOT_GIT_CI }}", stage)
        self.assertNotIn("contents: write", text)
        self.assertNotIn("pull_request_target", text)
        self.assertNotIn("workflow_dispatch", text)
        self.assertEqual(text.count("persist-credentials: false"), 2)
        self.assertEqual(text.count("ref: ${{ github.sha }}"), 2)

    def test_ordinary_intake_does_not_request_credential(self):
        for path in WORKFLOW.parent.glob("*.yml"):
            if path != WORKFLOW:
                self.assertNotIn("XPR_DOT_GIT_CI", path.read_text(encoding="utf-8"), path.name)

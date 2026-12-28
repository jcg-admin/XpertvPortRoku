"""Comprueba que el laboratorio no se confunda con aceptación física."""

from copy import deepcopy
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import project_management_own_sprint as sprint


class RokuLabProjectionTest(unittest.TestCase):
    root = Path(__file__).resolve().parents[3]

    def test_blocked_lab_projects_without_qualification_credit(self):
        summary = {}
        edges = []
        sprint.apply_roku_lab(self.root, edges, summary)
        self.assertEqual(edges[0][0], "XPR-ROKU-LAB-0001")
        self.assertEqual(edges[0][3], "blocked_preflight")
        self.assertEqual(summary["roku_lab_builds"][0]["physical"], "NOT_RUN")
        self.assertIsNone(summary["roku_lab_builds"][0]["artifact_sha256"])
        self.assertEqual(summary["roku_lab_builds"][0]["private_construction"]["status"],
                         "BUILT_PRIVATE")
        self.assertIn("private_lab_only_not_product_acceptance", [edge[3] for edge in edges])

    def test_blocked_lab_cannot_claim_an_installed_artifact(self):
        read = sprint.audit.read
        data = deepcopy(read(self.root, sprint.LAB_SOURCE))
        data["builds"][0]["installation"]["status"] = "PASS"
        with patch.object(sprint.audit, "read", side_effect=lambda root, path:
                          data if path == sprint.LAB_SOURCE else read(root, path)):
            with self.assertRaisesRegex(ValueError, "blocked laboratory"):
                sprint.apply_roku_lab(self.root, [], {})

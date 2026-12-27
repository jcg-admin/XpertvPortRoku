"""Asegura la identidad histórica de los fixtures de Portal."""
from pathlib import Path
import sys
import unittest

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import project_management_portal as portal


class PortalArchiveFixtureTests(unittest.TestCase):
    def test_checks_archived_fixtures_without_retired_paths(self):
        root = TOOLS.parents[1]
        fixtures = portal.audit.read(root, portal.CONTROL)["fixtures"]
        portal.verify_archived_fixtures(root, fixtures)
        modified = dict(fixtures)
        ref = fixtures["poster-provenance"]
        modified["poster-provenance"] = dict(ref, sha256="0" * 64)
        with self.assertRaisesRegex(ValueError, "Changed Portal"):
            portal.verify_archived_fixtures(root, modified)

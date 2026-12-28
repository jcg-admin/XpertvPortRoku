"""Protege las entradas de una observación histórica de autonomía."""

import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

TOOLS = Path(__file__).resolve().parents[1]
ROOT = TOOLS.parents[1]
sys.path.insert(0, str(TOOLS))
import project_management_network_autonomy as autonomy


class NetworkAutonomyProbeSourcesTests(unittest.TestCase):
    def test_probe_fixture_remains_bound_to_its_historical_revision(self):
        scope = json.loads((ROOT / autonomy.CONTROL).read_text(encoding="utf-8"))
        with TemporaryDirectory() as directory:
            working = Path(directory)
            fixture = working / scope["renewal_fixture"]["path"]
            fixture.parent.mkdir(parents=True)
            startup = scope["startup_fixture"]["path"]
            (working / startup).write_bytes((ROOT / startup).read_bytes())
            fixture.write_text("new active callback fixture\n", encoding="utf-8")
            real_git = autonomy.audit.git
            with patch.object(autonomy.audit, "git",
                              side_effect=lambda _root, *args: real_git(ROOT, *args)):
                autonomy.check_probe_sources(working, scope)

    def test_modified_expected_fixture_digest_is_rejected(self):
        scope = json.loads((ROOT / autonomy.CONTROL).read_text(encoding="utf-8"))
        scope["renewal_fixture"]["sha256"] = "0" * 64
        with self.assertRaisesRegex(ValueError, "Network autonomy evidence changed"):
            autonomy.check_probe_sources(ROOT, scope)

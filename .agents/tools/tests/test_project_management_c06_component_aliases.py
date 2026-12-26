"""Los alias no deben convertirse en cobertura ni en archivos ficticios."""
from copy import deepcopy
from pathlib import Path
import subprocess
import sys
import unittest

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import project_management_roku_native as native

ROOT = TOOLS.parents[1]


class ComponentAliasesTests(unittest.TestCase):
    def setUp(self):
        self.record = native.audit.read(ROOT, native.C06_ALIASES)

    def test_rename_preserves_sources_and_xml(self):
        rows = list(native.checked_component_aliases(ROOT, self.record))
        self.assertEqual(len(rows), 4)
        self.assertEqual({revision for _, _, _, revision in rows}, {
            "ccaef63adf02d1c631cf9bce81d979f157781869",
            "cbebe04353bdd08068304ecd9c78a8e92b92c375",
        })

    def test_unsupported_verified_claim_is_rejected(self):
        record = deepcopy(self.record)
        record["components"][0]["verified_revision"] = record["baseline"]
        with self.assertRaises((ValueError, subprocess.CalledProcessError)):
            list(native.checked_component_aliases(ROOT, record))

    def test_duplicates_and_acceptance_claim_are_rejected(self):
        self.record["components"].append(deepcopy(self.record["components"][0]))
        with self.assertRaises(ValueError):
            list(native.checked_component_aliases(ROOT, self.record))
        self.record["components"].pop()
        self.record["scope"] = "accepted"
        with self.assertRaisesRegex(ValueError, "transfer acceptance"):
            list(native.checked_component_aliases(ROOT, self.record))

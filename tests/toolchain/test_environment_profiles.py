"""Comprueba que los perfiles de ingeniería no concedan autoridad."""

import json
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
PROFILES = ROOT / "build" / "environments"
POLICIES = {
    "development": {"provision": "explicit", "verify": "offline", "package": "blocked", "deploy": "blocked"},
    "test": {"provision": "blocked", "verify": "offline", "package": "blocked", "deploy": "blocked"},
    "lab": {"provision": "blocked", "verify": "offline",
            "package": "supervised_lab_and_packaging_adjudication_required", "deploy": "blocked"},
    "staging": {"provision": "blocked", "verify": "offline", "package": "blocked", "deploy": "blocked"},
    "production": {"provision": "blocked", "verify": "blocked", "package": "blocked", "deploy": "blocked"},
}


class EnvironmentProfilesTests(unittest.TestCase):
    def test_profiles_define_distinct_artifact_boundaries(self):
        for profile, actions in POLICIES.items():
            with self.subTest(profile=profile):
                config = json.loads((PROFILES / f"{profile}.json").read_text(encoding="utf-8"))
                self.assertEqual(config["profile"], profile)
                self.assertEqual(config["operations"], actions)
                self.assertFalse(config["grants_authority"])
                self.assertTrue(config["inputs"])
                self.assertTrue(config["outputs"])
                self.assertEqual(config["external_authority"], "Direccion")
                self.assertEqual(config["constraints"], ["C06", "Quality Gate", "BLD07"])

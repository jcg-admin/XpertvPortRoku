"""Controles de correspondencia para el recibo de fuentes Roku."""

from copy import deepcopy
import unittest

from bind_source_proof import bind


class SourceProofTest(unittest.TestCase):
    def setUp(self):
        self.revision = "1" * 40
        self.app_hash, self.lib_hash = "a" * 64, "b" * 64
        self.manifests = {
            "xupertv-app": ("2.0.57", self.app_hash),
            "xupertv-lib": ("2.0.57", self.lib_hash),
        }
        self.compiled = {
            "scope": "independent_roku_project_source_compile",
            "source_revision": self.revision,
            "projects": [
                dict(project=role, source_revision=self.revision, manifest_sha256=digest,
                     compile="PASS", package_generated=False, staging_written=False,
                     deploy=False, physical="NOT_RUN")
                for role, (_, digest) in self.manifests.items()
            ],
        }
        self.composed = {
            "source_revision": self.revision, "source_profile": "development",
            "source_tree": "composed-roku",
            "source_roots": ["xupertv-app/src", "xupertv-lib/src"],
            "version": "2.0.57", "files": {"manifest": self.app_hash},
            "package_generated": False, "native": "NOT_RUN", "network": False,
        }

    def test_links_exact_manifests_and_preserves_distinct_evidence(self):
        report = bind(self.revision, self.compiled, self.composed, self.manifests)
        self.assertEqual(report["source_revision"], self.revision)
        self.assertEqual(report["version"], "2.0.57")
        self.assertEqual(report["independent_compile"], self.compiled)
        self.assertEqual(report["development_composition"], self.composed)
        self.assertEqual(report["runtime"], "NOT_RUN")

    def test_rejects_crossed_revision_role_profile_version_and_manifest(self):
        for target, key, value in (
            ("compile", "source_revision", "2" * 40),
            ("app", "source_revision", "2" * 40),
            ("app", "project", "xupertv-lib"),
            ("app", "manifest_sha256", self.lib_hash),
            ("app", "physical", "PASS"),
            ("compose", "source_profile", "owned-roku"),
            ("compose", "source_revision", "2" * 40),
            ("compose", "version", "2.0.99"),
            ("compose", "files", {"manifest": self.lib_hash}),
            ("compose", "source_roots", ["xupertv-roku"]),
        ):
            compiled, composed = deepcopy(self.compiled), deepcopy(self.composed)
            {"compile": compiled, "compose": composed, "app": compiled["projects"][0]}[target][key] = value
            with self.subTest(target=target, key=key), self.assertRaises(ValueError):
                bind(self.revision, compiled, composed, self.manifests)
        self.manifests["xupertv-lib"] = ("2.0.99", self.lib_hash)
        with self.assertRaises(ValueError):
            bind(self.revision, self.compiled, self.composed, self.manifests)

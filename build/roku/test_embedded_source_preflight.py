"""Vincula evidencia local coherente, sin admitir archivos de biblioteca."""

from copy import deepcopy
import unittest

from embedded_source_preflight import bind_preflight
from library_provider import MANIFEST_PATH, ROOT_PATH


class EmbeddedSourcePreflightTest(unittest.TestCase):
    def setUp(self):
        self.revision = "1" * 40
        self.provider = dict(
            scope="roku_library_provider_source_proof", source_revision=self.revision,
            provider="XuperTVLib", rsg_version="1.3", qualified_root="XuperTVLib:LibraryRoot",
            files={MANIFEST_PATH: "a" * 64, ROOT_PATH: "b" * 64},
            package_generated=False, runtime="NOT_RUN",
        )
        common = dict(source_revision=self.revision, compile="PASS", physical="NOT_RUN",
                      runtime="NOT_RUN", package_generated=False, staging_written=False,
                      deploy=False, node="22.16.0", brighterscript="0.73.9",
                      lock_sha256="c" * 64, compile_profile_sha256="d" * 64,
                      compile_input_sha256="e" * 64)
        self.host = dict(common, scope="roku_bootstrap_host_source_compile", project="xupertv-app",
                         entry_scene="BootstrapScene", library_archive_present=False)
        self.library = dict(common, scope="roku_library_project_source_compile", project="xupertv-lib",
                            manifest_sha256="a" * 64, library_root_sha256="b" * 64)

    def test_proves_source_scope_only(self):
        result = bind_preflight(self.revision, self.provider, self.host, self.library)
        self.assertEqual(result["source_revision"], self.revision)
        self.assertEqual(result["embedded_slot"], "pkg:/lib/xupertv-lib.zip")
        self.assertEqual(result["embedded_slot_state"], "ABSENT")
        self.assertEqual(result["runtime"], "NOT_RUN")
        self.assertEqual(result["authorization"], "NOT_CONFERRED")

    def test_rejects_mixed_or_inconsistent_evidence(self):
        for part, key, value in (
            ("host", "source_revision", "2" * 40),
            ("library", "source_revision", "2" * 40),
            ("provider", "source_revision", "2" * 40),
            ("library", "project", "xupertv-app"),
            ("host", "project", "xupertv-lib"),
            ("host", "library_archive_present", True),
            ("host", "entry_scene", "MainScene"),
            ("library", "manifest_sha256", "e" * 64),
            ("library", "library_root_sha256", "e" * 64),
            ("library", "lock_sha256", "e" * 64),
            ("library", "compile", "FAIL"),
            ("provider", "provider", "Other"),
            ("provider", "rsg_version", "1.2"),
            ("host", "runtime", "PASS"),
            ("library", "package_generated", True),
        ):
            records = deepcopy(dict(provider=self.provider, host=self.host, library=self.library))
            records[part][key] = value
            with self.subTest(part=part, key=key), self.assertRaises(ValueError):
                bind_preflight(self.revision, **records)

    def test_identity_requires_opt_in_marker_and_equal_valid_hashes(self):
        host = dict(self.host, entry_transform="identity",
                    tracked_main_sha256="a" * 64, compiled_main_sha256="a" * 64)
        bind_preflight(self.revision, self.provider, host, self.library, bootstrap_identity=True)
        with self.assertRaises(ValueError):
            bind_preflight(self.revision, self.provider, host, self.library)
        for patch in ({"entry_transform": None}, {"compiled_main_sha256": "b" * 64},
                      {"tracked_main_sha256": "bad", "compiled_main_sha256": "bad"}):
            with self.subTest(patch=patch), self.assertRaises(ValueError):
                bind_preflight(self.revision, self.provider, {**host, **patch}, self.library,
                               bootstrap_identity=True)

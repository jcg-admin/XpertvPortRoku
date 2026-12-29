"""Controles de custodia y transición que no generan un paquete LAB."""

import json
import os
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from lab0010_private_build import SOURCE, custody_target, evidence_from_authority, verified_package


class PrivateBuildFlowTests(unittest.TestCase):
    def setUp(self):
        scratch = TemporaryDirectory(prefix="xpr-private-build-fixture-")
        self.addCleanup(scratch.cleanup)
        self.root = Path(scratch.name)
        self.repo = self.root / "source"
        self.repo.mkdir()

    @unittest.skipUnless(os.name == "posix", "POSIX custody only")
    def test_custody_is_new_private_direct_and_outside_repository(self):
        destination = self.root / "custody"
        self.assertEqual(custody_target(destination, self.repo), destination)
        self.assertEqual(destination.stat().st_mode & 0o777, 0o700)
        indirect = self.root / "indirect"
        indirect.symlink_to(destination, target_is_directory=True)
        for denied in (destination, indirect / "next", self.repo / "next", Path("relative")):
            with self.subTest(path=denied), self.assertRaises(ValueError):
                custody_target(denied, self.repo)

    @unittest.skipUnless(os.name == "posix", "POSIX custody only")
    def test_shared_custody_is_rejected(self):
        self.root.chmod(0o750)
        with self.assertRaisesRegex(ValueError, "owner-only"):
            custody_target(self.root / "custody", self.repo)

    def test_authority_refuses_wrong_phase_and_product_identity(self):
        report = dict(phase="inner", policy_candidate={"admission": {}},
                      evidence={"revision": SOURCE}, applied=False, installed=False, published=False)
        self.assertEqual(evidence_from_authority(report, "inner"),
                         (report["policy_candidate"], report["evidence"]))
        for change in (dict(phase="outer"), dict(applied=True), dict(installed=True),
                       dict(published=True), dict(evidence={"revision": "a" * 40})):
            with self.subTest(change=change), self.assertRaises(ValueError):
                evidence_from_authority(report | change, "inner")

    def test_archive_bytes_must_match_the_writer_receipt(self):
        path = self.root / "fake.zip"
        path.write_bytes(b"fixture")
        receipt = self.root / "receipt.json"
        authority = "a" * 40
        receipt.write_text(json.dumps(dict(
            scope="roku_private_inner_library_build", revision=SOURCE, recipe_revision=authority,
            published=False, runtime="NOT_RUN", archive_verified=True, bytes=7, sha256="a" * 64)),
            encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "differs"):
            verified_package(path, receipt, "roku_private_inner_library_build", authority)

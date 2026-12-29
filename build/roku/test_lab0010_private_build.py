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

    def test_private_environment_refuses_inherited_execution_configuration(self):
        from unittest.mock import patch
        from lab0010_private_build import environment

        with patch.dict(os.environ, {"PATH": "/untrusted", "BASH_ENV": "/untrusted",
                                     "LD_PRELOAD": "/untrusted", "NODE_OPTIONS": "bad",
                                     "GIT_DIR": "/untrusted", "PYTHONPATH": "/untrusted"}):
            isolated = environment(self.root)
        self.assertEqual(isolated["PATH"], "/usr/bin:/bin")
        for name in ("BASH_ENV", "LD_PRELOAD", "NODE_OPTIONS", "GIT_DIR", "PYTHONPATH"):
            self.assertNotIn(name, isolated)

    def test_plan_uses_fresh_locked_tools_not_preinstalled_executables(self):
        from unittest.mock import patch
        from lab0010_private_build import source_plan

        prepared = self.root / "fresh-node"
        compiler = self.root / "fresh-bsc"
        runtime = {"PATH": "/usr/bin:/bin"}
        with patch("lab0010_qualification.install_tools", return_value=(
                prepared, self.root / "unused-brs", compiler, runtime)) as provision, \
                patch("lab0010_private_build.execute_tool", return_value=b"plan") as execute:
            self.assertEqual(source_plan(self.repo, runtime, self.root, self.root), b"plan")
        self.assertTrue(provision.called)
        execute.assert_called_once_with(self.repo, runtime, "embedded_source_assembly",
                                        "--revision", SOURCE, "--node", prepared,
                                        "--toolchain", compiler, "--bootstrap-entry-identity")

    def test_plan_rejects_provision_failure_before_execution(self):
        from unittest.mock import patch
        from lab0010_private_build import source_plan

        with patch("lab0010_qualification.install_tools", side_effect=ValueError("Pin differs")), \
                patch("lab0010_private_build.execute_tool") as execute, \
                self.assertRaisesRegex(ValueError, "Pin differs"):
            source_plan(self.repo, {}, self.root, self.root)
        execute.assert_not_called()

    def test_authority_binds_nonhistorical_product_revision(self):
        report = dict(phase="inner", policy_candidate={"admission": {}},
                      evidence={"revision": "a" * 40}, applied=False, installed=False, published=False)
        self.assertEqual(evidence_from_authority(report, "inner", revision="a" * 40),
                         (report["policy_candidate"], report["evidence"]))
        with self.assertRaises(ValueError):
            evidence_from_authority(report, "inner", revision="b" * 40)

    def test_recipe_authority_binds_current_and_reviewed_commits_and_all_files(self):
        from hashlib import sha256
        from lab0010_private_build import validate_recipe_authority
        from verify_qualification_gate import REVIEWED_RECIPE_FILES

        blob = lambda name: name.encode()
        files = {name: sha256(blob(name)).hexdigest() for name in REVIEWED_RECIPE_FILES}
        authority = {"revision": "b" * 40, "reviewed_revision": "a" * 40, "files": files}
        check = lambda record: validate_recipe_authority(
            {"recipe_authority": record}, "a" * 40, "b" * 40, blob)
        check(authority)
        for change in (dict(revision="c" * 40), dict(reviewed_revision="d" * 40),
                       dict(files={}), dict(files=files | {"unreviewed": "a" * 64})):
            with self.subTest(change=change), self.assertRaises(ValueError):
                check(authority | change)

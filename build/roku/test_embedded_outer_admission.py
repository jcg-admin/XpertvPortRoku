"""Prueba que la revisión exterior estricta no acepte anclas del llamador."""

import json
import os
from pathlib import Path
import shutil
import struct
import subprocess
import unittest

from embedded_archive_guard import HOST_MEMBERS
import test_embedded_library_build as fixture
from test_embedded_archive_guard import MANIFEST


ROOT = Path(__file__).resolve().parents[2]
ENTRY = "build/ci/embedded_outer_admission.sh"
VERIFIER = "build/roku/embedded_outer_admission.py"


@unittest.skipUnless(os.name == "posix" and shutil.which("sh") and shutil.which("git"),
                     "Requires POSIX fixture Git")
class EmbeddedOuterAdmissionTest(unittest.TestCase):
    def setUp(self, *, historical_tooling=False):
        inner = fixture.EmbeddedLibraryBuildTest()
        inner.setUp()
        self.addCleanup(inner.doCleanups)
        self.inner = inner
        if historical_tooling:
            path = inner.repo / "build/roku/embedded_library_build.py"
            path.write_bytes(path.read_bytes() + b"\n# Prior synthetic tooling version.\n")
        for name in (ENTRY, VERIFIER, "build/roku/embedded_outer_readiness.py",
                     "build/roku/embedded_inner_provenance.py", "build/roku/embedded_zip_canonical.py",
                     "build/roku/recipe_identity.py"):
            path = ROOT / name
            inner.write(inner.repo / name, path.read_bytes() if path.exists() else b"")
        host = dict.fromkeys(HOST_MEMBERS, b"Fixture")
        host["manifest"] = MANIFEST
        host["components/BootstrapScene/BootstrapScene.brs"] = (
            b'm.libraryLoader.uri = "pkg:/lib/xupertv-lib.zip"\n')
        for name, data in host.items():
            inner.write(inner.repo / "xupertv-app/src" / name, data)
        inner.commit("Record synthetic host and library")
        inner.revision = inner.git("rev-parse", "HEAD").stdout.strip()
        inner.admit_fixture(host=host)
        self.authority = inner.git("rev-parse", "HEAD").stdout.strip()
        self.recipe = inner.work / "inner recipe.json"
        inner.write(self.recipe, inner.invoke("recipe").stdout)
        built = inner.build()
        self.assertEqual(built.returncode, 0, built.stderr)
        self.receipt = inner.work / "inner receipt.json"
        inner.write(self.receipt, built.stdout)
        self.outer = inner.work / "outer contract.json"
        self.contract = dict(
            json.loads(inner.contract.read_bytes()), phase="outer",
            library_slot="pkg:/lib/xupertv-lib.zip", library_sha256=fixture.digest(inner.output.read_bytes()),
            inner_receipt_sha256=fixture.digest(self.receipt.read_bytes()), inner_authority_commit=self.authority,
            recipe_sha256=fixture.digest((inner.repo / VERIFIER).read_bytes()),
        )

    def admit_outer(self):
        inner = self.inner
        inner.write_json(self.outer, self.contract)
        policy = inner.policy_record["admission"]
        policy["package_authorization_sha256"] = fixture.digest(self.outer.read_bytes())
        inner.write_json(inner.policy, inner.policy_record)
        inner.commit("Select synthetic outer contract")

    def inspect(self):
        inner = self.inner
        return subprocess.run(
            ["sh", ENTRY, inner.revision, str(self.outer), str(inner.plan), str(inner.evidence),
             str(inner.output), str(self.receipt), str(inner.contract), str(self.recipe), str(inner.evidence)],
            cwd=inner.repo, capture_output=True, timeout=25,
        )

    def test_consumes_exact_adjudicated_receipt_and_historical_commit(self):
        self.admit_outer()
        result = self.inspect()
        self.assertEqual(result.returncode, 0, result.stderr)
        report = json.loads(result.stdout)
        self.assertEqual(report["inner_provenance"]["admission_revision"], self.authority)
        self.assertEqual(report["inner_receipt_sha256"], self.contract["inner_receipt_sha256"])
        self.assertEqual(report["authorization"], "NOT_CONFERRED")
        self.assertTrue(report["inner_archive_canonical"])
        self.assertFalse(report["package_generated"])

    def test_rejects_adjudicated_archive_with_noncanonical_local_metadata(self):
        raw = bytearray(self.inner.output.read_bytes())
        struct.pack_into("<H", raw, 10, 1)
        changed = bytes(raw)
        self.inner.output.write_bytes(changed)
        receipt = json.loads(self.receipt.read_bytes())
        receipt["sha256"] = fixture.digest(changed)
        self.inner.write_json(self.receipt, receipt)
        self.contract["library_sha256"] = receipt["sha256"]
        self.contract["inner_receipt_sha256"] = fixture.digest(self.receipt.read_bytes())
        self.admit_outer()

        result = self.inspect()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(b"Noncanonical embedded ZIP local header", result.stderr)
        self.assertFalse(result.stdout)

    def test_never_falls_back_to_legacy_outer_contract(self):
        del self.contract["inner_authority_commit"]
        del self.contract["inner_receipt_sha256"]
        self.admit_outer()
        result = self.inspect()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(b"contract fields", result.stderr)
        self.assertFalse(result.stdout)

    def test_refuses_replacement_even_if_receipt_parses_identically(self):
        self.admit_outer()
        self.receipt.write_bytes(self.receipt.read_bytes() + b"\n")
        result = self.inspect()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(b"Inner receipt pin differs", result.stderr)

    def test_historical_anchor_must_pass_current_and_historical_scope(self):
        selected = self.inner.git("rev-parse", "HEAD^").stdout.strip()
        self.contract["inner_authority_commit"] = selected
        self.admit_outer()
        result = self.inspect()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(b"direction_admission_absent", result.stderr)
        self.assertFalse(result.stdout)

    def test_requires_a_distinct_outer_admission_before_reading_the_inner_archive(self):
        self.inner.write_json(self.outer, self.contract)
        self.inner.output.unlink()
        result = self.inspect()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(b"package_authorization_not_adjudicated", result.stderr)
        self.assertFalse(result.stdout)

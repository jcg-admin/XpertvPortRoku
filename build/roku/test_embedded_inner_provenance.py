"""Caracteriza admisión histórica con un Git desechable y sólo datos sintéticos."""

import json
import os
from pathlib import Path
import shutil
import subprocess
import unittest

import test_embedded_library_build as inner_fixture


ROOT = Path(__file__).resolve().parents[2]
WRAPPER = "build/ci/embedded_inner_provenance.sh"
VERIFY = "build/roku/embedded_inner_provenance.py"


@unittest.skipUnless(os.name == "posix" and shutil.which("sh") and shutil.which("git"),
                     "Requires POSIX fixture Git")
class EmbeddedInnerProvenanceTest(unittest.TestCase):
    def setUp(self):
        inner = inner_fixture.EmbeddedLibraryBuildTest()
        inner.setUp()
        self.addCleanup(inner.doCleanups)
        self.inner = inner
        for name in (WRAPPER, VERIFY, "build/roku/embedded_outer_readiness.py",
                     "build/roku/recipe_identity.py"):
            path = ROOT / name
            inner.write(inner.repo / name, path.read_bytes() if path.exists() else b"")
        inner.commit("Install synthetic provenance checker")
        inner.admit_fixture()
        self.anchor = inner.git("rev-parse", "HEAD").stdout.strip()
        self.recipe = inner.work / "recipe.json"
        inner.write(self.recipe, inner.invoke("recipe").stdout)
        result = inner.build()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.receipt = inner.work / "receipt.json"
        inner.write(self.receipt, result.stdout)
        # El siguiente estado ya no admite el contrato interno, como sucede
        # cuando Dirección sustituye un digest de admisión por el de outer.
        del inner.policy_record["admission"]
        inner.write_json(inner.policy, inner.policy_record)
        inner.commit("Retire the synthetic inner admission")

    def invoke(self, *, anchor=None, receipt=None, library=None):
        inner = self.inner
        return subprocess.run(
            ["sh", WRAPPER, inner.revision, self.anchor if anchor is None else anchor,
             str(inner.evidence), str(inner.contract), str(inner.plan), str(self.recipe),
             str(inner.output if library is None else library), str(self.receipt if receipt is None else receipt)],
            cwd=inner.repo, capture_output=True, timeout=15,
        )

    def test_accepts_only_historical_exact_admission_and_never_confers_authority(self):
        result = self.invoke()
        self.assertEqual(result.returncode, 0, result.stderr)
        report = json.loads(result.stdout)
        self.assertEqual(report["admission_revision"], self.anchor)
        self.assertEqual(report["library_sha256"], inner_fixture.digest(self.inner.output.read_bytes()))
        self.assertEqual(report["authorization"], "NOT_CONFERRED")
        self.assertFalse(report["package_generated"])

    def test_a_receipt_cannot_elect_its_own_anchor(self):
        head = self.inner.git("rev-parse", "HEAD").stdout.strip()
        changed = json.loads(self.receipt.read_bytes())
        changed["recipe_revision"] = head
        self.inner.write_json(self.receipt, changed)
        for anchor, diagnostic in ((self.anchor, b"recipe revision differs"), (head, b"direction_admission_absent")):
            with self.subTest(anchor=anchor):
                result = self.invoke(anchor=anchor)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(diagnostic, result.stderr)
                self.assertFalse(self.invoke(anchor="HEAD").stdout)

    def test_rejects_modified_sources_of_historical_authority_and_bad_archive(self):
        for path, diagnostic in (
            (self.recipe, b"Observed recipe pin differs"),
            (self.inner.contract, b"package_authorization_not_adjudicated"),
            (self.inner.evidence.parent / "functional_red_green.log", b"evidence_not_verified_functional_red_green"),
        ):
            with self.subTest(path=path):
                original = path.read_bytes()
                path.write_bytes(original + b"\n")
                result = self.invoke()
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(diagnostic, result.stderr)
                path.write_bytes(original)
        invalid = self.inner.output.parent / "other.zip"
        self.inner.write(invalid, b"Not a ZIP")
        result = self.invoke(library=invalid)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(b"receipt differs", result.stderr)

    def test_adjudicated_recipe_digest_does_not_hide_wrong_git_code(self):
        recipe = json.loads(self.recipe.read_bytes())
        recipe["files"]["build/ci/embedded_library_build.sh"] = "d" * 64
        self.inner.write_json(self.recipe, recipe)
        contract = json.loads(self.inner.contract.read_bytes())
        contract["recipe_sha256"] = inner_fixture.digest(self.recipe.read_bytes())
        self.inner.write_json(self.inner.contract, contract)
        policy = json.loads(self.inner.git(
            "show", f"{self.anchor}:build/roku-only/qualification_gate.json",
        ).stdout)
        policy["admission"]["package_authorization_sha256"] = inner_fixture.digest(self.inner.contract.read_bytes())
        self.inner.write_json(self.inner.policy, policy)
        self.inner.commit("Pin invalid recipe in synthetic decision")
        result = self.invoke(anchor=self.inner.git("rev-parse", "HEAD").stdout.strip())
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(b"Historical inner recipe code identities differ", result.stderr)

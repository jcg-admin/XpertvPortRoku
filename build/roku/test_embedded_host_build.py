"""Ejecuta el writer exterior sólo con repositorios y custodia sintéticos."""

from hashlib import sha256
import json
import os
from pathlib import Path
import shutil
import subprocess
import unittest
from zipfile import ZipFile

from embedded_host_build import RECIPE_FILES
from embedded_library import LIBRARY_MEMBER
from embedded_zip_canonical import verify_canonical_zip
import test_embedded_outer_admission as outer


ROOT = Path(__file__).resolve().parents[2]
ENTRY = "build/ci/embedded_host_build.sh"


@unittest.skipUnless(os.name == "posix" and shutil.which("sh") and shutil.which("git"),
                     "Requires POSIX fixture Git")
class EmbeddedHostBuildTest(unittest.TestCase):
    def setUp(self):
        review = outer.EmbeddedOuterAdmissionTest()
        review.setUp(historical_tooling=True)
        self.addCleanup(review.doCleanups)
        self.review = review
        self.inner = review.inner
        self.custody = self.inner.work / "outer private custody"
        self.custody.mkdir(mode=0o700)
        self.output = self.custody / "XuperTV-Roku-2.0.57.zip"
        for name in RECIPE_FILES:
            self.inner.write(self.inner.repo / name, (ROOT / name).read_bytes())
        self.inner.commit("Record writer tooling after the synthetic product source")
        recipe = self.invoke("recipe")
        self.assertEqual(recipe.returncode, 0, recipe.stderr)
        self.assertEqual(json.loads(recipe.stdout)["scope"], "roku_embedded_outer_writer_recipe")
        self.review.contract["writer_recipe_sha256"] = sha256(recipe.stdout).hexdigest()

    def invoke(self, *args, lane="private"):
        return subprocess.run(["sh", ENTRY, *map(str, args)], cwd=self.inner.repo, capture_output=True,
                              env=dict(os.environ, XPR_EXECUTION_LANE=lane), timeout=30)

    def build(self, output=None, *, lane="private"):
        inner, review = self.inner, self.review
        return self.invoke(
            "build", inner.revision, review.outer, inner.plan, inner.evidence,
            inner.output, review.receipt, inner.contract, review.recipe, inner.evidence, output or self.output,
            lane=lane,
        )

    def test_writer_reuses_exact_nested_bytes_and_reports_separate_scope(self):
        self.review.admit_outer()
        result = self.build()
        self.assertEqual(result.returncode, 0, result.stderr)
        receipt = json.loads(result.stdout)
        archive = self.output.read_bytes()
        self.assertEqual(verify_canonical_zip(archive), 10)
        with ZipFile(self.output) as host:
            self.assertEqual(host.read(LIBRARY_MEMBER), self.inner.output.read_bytes())
        self.assertEqual(receipt["sha256"], sha256(archive).hexdigest())
        self.assertEqual(receipt["runtime"], "NOT_RUN")
        self.assertFalse(receipt["published"])
        self.assertNotEqual(self.build().returncode, 0)
        self.assertEqual(self.output.read_bytes(), archive)

    def test_missing_writer_pin_and_packaging_only_permission_are_insufficient(self):
        pin = self.review.contract.pop("writer_recipe_sha256")
        self.review.admit_outer()
        missing = self.build()
        self.assertNotEqual(missing.returncode, 0)
        self.assertIn(b"contract fields", missing.stderr)
        self.review.contract["writer_recipe_sha256"] = pin
        self.inner.policy_record["admission"]["authorized_actions"] = ["packaging"]
        self.review.admit_outer()
        denied = self.build()
        self.assertNotEqual(denied.returncode, 0)
        self.assertIn(b"action_not_authorized", denied.stderr)
        self.assertEqual(list(self.custody.iterdir()), [])

    def test_writer_closure_and_adjudication_fail_closed_before_any_output(self):
        self.inner.write_json(self.review.outer, self.review.contract)
        denied = self.build()
        self.assertNotEqual(denied.returncode, 0)
        self.assertIn(b"package_authorization_not_adjudicated", denied.stderr)
        self.review.contract["writer_recipe_sha256"] = "d" * 64
        self.review.admit_outer()
        mismatch = self.build()
        self.assertNotEqual(mismatch.returncode, 0)
        self.assertIn(b"Observed writer recipe pin differs", mismatch.stderr)
        self.assertEqual(list(self.custody.iterdir()), [])

    def test_rejects_public_lane_and_writer_contract_in_review_only_entry(self):
        self.review.admit_outer()
        result = self.build(lane="public")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(b"supervised private execution lane", result.stderr)
        preview = self.review.inspect()
        self.assertNotEqual(preview.returncode, 0)
        self.assertIn(b"contract fields", preview.stderr)
        self.assertEqual(list(self.custody.iterdir()), [])

    def test_outer_writer_refuses_changed_library_or_receipt_before_custody(self):
        self.review.admit_outer()
        for path, diagnostic in (
            (self.inner.output, b"Inner library pin differs"),
            (self.review.receipt, b"Inner receipt pin differs"),
        ):
            with self.subTest(path=path):
                raw = path.read_bytes()
                path.write_bytes(raw + b"\n")
                result = self.build()
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(diagnostic, result.stderr)
                self.assertEqual(list(self.custody.iterdir()), [])
                path.write_bytes(raw)

    def test_outer_writer_refuses_nonprivate_and_indirect_destinations(self):
        self.review.admit_outer()
        self.custody.chmod(0o755)
        unsafe = self.build()
        self.assertNotEqual(unsafe.returncode, 0)
        self.assertIn(b"directory accessible only to its owner", unsafe.stderr)
        self.custody.chmod(0o700)
        link = self.inner.work / "alias"
        link.symlink_to(self.custody, target_is_directory=True)
        indirect = self.build(link / self.output.name)
        self.assertNotEqual(indirect.returncode, 0)
        self.assertIn(b"direct private custody outside the checkout", indirect.stderr)
        self.assertEqual(list(self.custody.iterdir()), [])

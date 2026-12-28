"""Comprueba los límites de OTA sin artefactos, red ni ejecución física."""

from hashlib import sha256
import json
from pathlib import Path, PurePosixPath
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest


ROOT = Path(__file__).resolve().parents[2]
LAB = "e79c2c9131831bb86ba0aeb19a9bca3dca6f738d"
sys.path.insert(0, str(ROOT / "build/roku"))
from verify_qualification_gate import POLICY, REQUIRED, evaluate  # noqa: E402


class OtaBoundaryTests(unittest.TestCase):
    def test_lab_admission_does_not_authorize_ota_or_installation(self):
        policy = json.loads(POLICY.read_bytes())
        contract = "a" * 64
        approved = {"revision": LAB, "direction_reference": "synthetic",
                    "functional_scope": "supervised laboratory only",
                    "authorized_actions": ["packaging", "supervised_lab"],
                    "package_authorization_sha256": contract, "evidence": {}}
        policy["admission"] = approved
        record = {"revision": LAB, "baseline": policy["baseline"], "evidence": {}}
        with TemporaryDirectory() as tmp:
            root = Path(tmp)
            for criterion, kind in REQUIRED.items():
                path = root / (criterion + ".json")
                payload = json.dumps({"kind": kind}).encode("utf-8")
                path.write_bytes(payload)
                digest = sha256(payload).hexdigest()
                approved["evidence"][criterion] = digest
                record["evidence"][criterion] = {"kind": kind, "status": "PASS",
                                                  "revision": LAB, "sha256": digest,
                                                  "path": path.name}
            self.assertEqual(evaluate(policy, record, root, "packaging",
                                      package_authorization_sha256=contract), [])
            self.assertEqual(evaluate(policy, record, root, "supervised_lab"), [])
            self.assertIn("action_not_authorized", evaluate(policy, record, root, "physical_request"))
            approved["authorized_actions"].append("ota")
            self.assertEqual(evaluate(policy, record, root, "ota"), ["invalid_policy"])

    @unittest.skipUnless(shutil.which("git"), "Requires Git for the exact source plan")
    def test_exact_owned_lab_source_plan_excludes_ota_task(self):
        with TemporaryDirectory(prefix="xpr ota boundary ") as tmp:
            root = Path(tmp).resolve()
            proof = root / "proof.json"
            result = subprocess.run(
                [sys.executable, "-B", str(ROOT / "build/roku/prepare_sources.py"),
                 "--revision", LAB, "--proof", str(proof), str(root / "sources")],
                cwd=ROOT, capture_output=True, text=True, timeout=90,
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            receipt = json.loads(proof.read_bytes())
            self.assertEqual(receipt["source_revision"], LAB)
            self.assertEqual(len(receipt["files"]), 121)
            self.assertFalse(receipt["package_generated"])
            self.assertFalse(receipt["network"])
            stems = {PurePosixPath(name).stem.casefold() for name in receipt["files"]}
            self.assertTrue({"otakittask", "publicar_ota", "publish_ota"}.isdisjoint(stems))

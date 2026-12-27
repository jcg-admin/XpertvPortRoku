"""Controles negativos de admisión; no ejecutan empaquetado ni hardware."""
from copy import deepcopy
from hashlib import sha256
import json
from pathlib import Path
import tempfile
import unittest

from verify_qualification_gate import POLICY, REQUIRED, evaluate


class GateTests(unittest.TestCase):
    def test_real_policy_blocks_all_actions(self):
        policy = json.loads(POLICY.read_bytes())
        for action in ("packaging", "supervised_lab", "physical_request"):
            self.assertIn("direction_admission_absent", evaluate(policy, {}, POLICY.parent, action))

    def test_separate_authority_and_evidence(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            policy = json.loads(POLICY.read_bytes())
            rev = "1" * 40
            policy["admission"] = {"revision": rev, "direction_reference": "synthetic",
                                   "authorized_actions": ["packaging"],
                                   "functional_scope": "synthetic", "evidence": {}}
            record = {"revision": rev, "baseline": policy["baseline"], "evidence": {}}
            for criterion, kind in REQUIRED.items():
                artifact = root / (criterion + ".json")
                artifact.write_text(kind)
                digest = sha256(artifact.read_bytes()).hexdigest()
                policy["admission"]["evidence"][criterion] = digest
                record["evidence"][criterion] = {"kind": kind, "status": "PASS", "revision": rev,
                                                  "sha256": digest, "path": artifact.name}
            self.assertEqual(evaluate(policy, record, root, "packaging"), [])
            for action in ("supervised_lab", "physical_request"):
                self.assertIn("action_not_authorized", evaluate(policy, record, root, action))
            for superficial in ("unit", "compilation", "observability", "workbook"):
                altered = deepcopy(record)
                altered["evidence"]["functional_loopback"]["kind"] = superficial
                self.assertIn("missing_or_unqualified_functional_loopback",
                              evaluate(policy, altered, root, "packaging"))
            (root / record["evidence"]["functional_loopback"]["path"]).write_text("wrong")
            self.assertIn("evidence_not_verified_functional_loopback",
                          evaluate(policy, record, root, "packaging"))
            record["evidence"]["functional_red_green"]["path"] = "../outside"
            self.assertIn("evidence_not_verified_functional_red_green",
                          evaluate(policy, record, root, "packaging"))

    def test_package_contract_digest_has_independent_direction_binding(self):
        policy = json.loads(POLICY.read_bytes())
        digest = "a" * 64
        reasons = evaluate(policy, {}, POLICY.parent, "packaging",
                           package_authorization_sha256=digest)
        self.assertIn("package_authorization_not_adjudicated", reasons)
        policy["admission"] = {"package_authorization_sha256": digest}
        matching = evaluate(policy, {}, POLICY.parent, "packaging",
                            package_authorization_sha256=digest)
        other = evaluate(policy, {}, POLICY.parent, "packaging",
                         package_authorization_sha256="b" * 64)
        self.assertNotIn("package_authorization_not_adjudicated", matching)
        self.assertIn("package_authorization_not_adjudicated", other)

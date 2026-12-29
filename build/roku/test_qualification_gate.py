"""Controles negativos de admisión; no ejecutan empaquetado ni hardware."""
from copy import deepcopy
from hashlib import sha256
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import Mock, patch

import test_embedded_phase_contract as embedded_fixture

from verify_qualification_gate import POLICY, REQUIRED, evaluate
from verify_qualification_gate import HistoricalInnerInputs, generate_private_admission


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

class AutomatedGateTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.fixture = embedded_fixture.EmbeddedPhaseContractTest()
        self.fixture.setUp()
        self.policy = json.loads(POLICY.read_bytes())
        self.baseline = self.root / "baseline.zip"
        self.baseline.write_bytes(b"baseline package fixture")
        self.policy["baseline"]["sha256"] = sha256(self.baseline.read_bytes()).hexdigest()
        self.evidence = {"baseline": self.policy["baseline"],
                         "revision": self.fixture.revision, "evidence": {}}
        for criterion, kind in REQUIRED.items():
            path = self.root / criterion
            if criterion == "source_delta":
                path.write_text(json.dumps({"plan_sha256": sha256(self.fixture.plan_bytes).hexdigest(),
                                            "package_generated": False, "runtime": "NOT_RUN"}))
            else:
                path.write_text("synthetic test only: " + kind, encoding="utf-8")
            self.evidence["evidence"][criterion] = {
                "kind": kind, "status": "PASS", "revision": self.fixture.revision,
                "sha256": sha256(path.read_bytes()).hexdigest(), "path": criterion,
            }
        self.contract = json.dumps(self.fixture.inner).encode()
        self.producer = Mock(return_value=(self.evidence, "Private fixture regression"))

    def generate(self, *, producer=None, contract=None, phase="inner", plan=None):
        return generate_private_admission(
            self.policy, self.fixture.revision, phase,
            self.contract if contract is None else contract,
            self.fixture.plan_bytes if plan is None else plan,
            self.fixture.recipe_bytes, self.root, baseline_package=self.baseline,
            produce_evidence=producer,
        )

    def test_missing_trusted_producer_cannot_confer_authority(self):
        with self.assertRaisesRegex(ValueError, "Trusted qualification producer"):
            self.generate()

    def test_generated_policy_pins_three_evidence_files_and_exact_contract(self):
        decision = self.generate(producer=self.producer)
        self.producer.assert_called_once_with(self.fixture.revision, "inner", self.root)
        admission = decision["policy_candidate"]["admission"]
        contract_sha = sha256(self.contract).hexdigest()
        self.assertEqual(admission["package_authorization_sha256"], contract_sha)
        self.assertEqual(set(admission["authorized_actions"]), {"packaging", "supervised_lab"})
        self.assertEqual(admission["evidence"], {
            key: outcome["sha256"] for key, outcome in self.evidence["evidence"].items()
        })
        self.assertEqual(evaluate(decision["policy_candidate"], decision["evidence"], self.root,
                                  "packaging", package_authorization_sha256=contract_sha), [])
        self.assertIn("package_authorization_not_adjudicated",
                      evaluate(decision["policy_candidate"], self.evidence, self.root, "packaging",
                               package_authorization_sha256=sha256(self.contract + b" ").hexdigest()))
        self.assertIn("action_not_authorized",
                      evaluate(decision["policy_candidate"], self.evidence, self.root, "physical_request"))
        self.assertIsNone(self.policy["admission"])

    def test_outer_candidate_requires_distinct_exact_writer_and_inner_provenance(self):
        writer = b"outer writer fixture"
        inner = HistoricalInnerInputs(self.root / "inner-evidence.json", self.contract,
                                      self.fixture.recipe_bytes, b"inner ZIP fixture", b"inner receipt")
        inner_policy = self.generate(producer=self.producer)["policy_candidate"]
        self.producer.reset_mock()
        outer = dict(self.fixture.outer, inner_authority_commit="2" * 40,
                     inner_receipt_sha256=sha256(inner.receipt).hexdigest(),
                     library_sha256=sha256(inner.library).hexdigest(),
                     writer_recipe_sha256=sha256(writer).hexdigest())
        raw = json.dumps(outer).encode()

        def generate_outer(policy=inner_policy, writer_recipe=writer, inputs=inner):
            return generate_private_admission(
                policy, self.fixture.revision, "outer", raw, self.fixture.plan_bytes,
                self.fixture.recipe_bytes, self.root, baseline_package=self.baseline,
                produce_evidence=self.producer, writer_recipe=writer_recipe, historical_inner=inputs,
            )

        with patch("embedded_inner_provenance.verify_inner_provenance", return_value={"fixture": True}) as prove:
            candidate = generate_outer()
            prove.assert_called_once_with(
                self.fixture.revision, outer["inner_authority_commit"], inner.evidence, inner.contract,
                self.fixture.plan_bytes, inner.recipe, inner.library, inner.receipt,
            )
            self.assertEqual(candidate["inner_provenance"], {"fixture": True})
            self.assertEqual(candidate["policy_candidate"]["admission"]["package_authorization_sha256"],
                             sha256(raw).hexdigest())
            self.assertEqual(inner_policy["admission"]["package_authorization_sha256"],
                             sha256(self.contract).hexdigest())
            self.producer.assert_called_once_with(self.fixture.revision, "outer", self.root)
            with self.assertRaisesRegex(ValueError, "Observed writer recipe pin differs"):
                generate_outer(writer_recipe=b"other")
            with self.assertRaisesRegex(ValueError, "Historical inner authority"):
                generate_outer(policy=self.policy)
            with self.assertRaisesRegex(ValueError, "Historical inner authority"):
                generate_outer(inputs=HistoricalInnerInputs(
                    inner.evidence, inner.contract, inner.recipe, inner.library, b"changed",
                ))
            self.assertEqual(prove.call_count, 1)
            self.assertEqual(self.producer.call_count, 1)

    def test_cli_has_no_fallback_to_untrusted_producer(self):
        script = self.root / "verify_qualification_gate.py"
        script.write_bytes((POLICY.parents[1] / "roku/verify_qualification_gate.py").read_bytes())
        argv = [sys.executable, "-B", str(script),
                "generate-private-admission", "--revision", self.fixture.revision, "--phase", "inner",
                "--tools-revision", self.fixture.revision,
                "--baseline-package", str(self.baseline), "--contract", str(self.root / "contract"),
                "--source-plan", str(self.root / "sources"), "--recipe", str(self.root / "recipe"),
                "--custody", str(self.root)]
        for lane, expected in (("public", "Expected the private execution lane"),
                               ("private", "Trusted qualification producer is not configured")):
            with self.subTest(lane=lane):
                result = subprocess.run(argv, check=False, capture_output=True, text=True,
                                        env=dict(os.environ, XPR_EXECUTION_LANE=lane))
                self.assertEqual(result.returncode, 2)
                self.assertIn(expected, result.stderr)
                self.assertEqual(result.stdout, "")

    def test_altered_baseline_package_stops_before_running_producer(self):
        self.baseline.write_bytes(b"unknown baseline")
        with self.assertRaisesRegex(ValueError, "Baseline package SHA-256 differs"):
            self.generate(producer=self.producer)
        self.producer.assert_not_called()

    def test_altered_contract_or_source_plan_stops_before_running_producer(self):
        for args in ({"phase": "outer"}, {"plan": b"forged"},
                     {"contract": self.contract.replace(b"1111", b"2222", 1)}):
            with self.subTest(args=args), self.assertRaises(ValueError):
                self.generate(producer=self.producer, **args)
        self.producer.assert_not_called()

    def test_unqualified_or_tampered_evidence_cannot_confer_authority(self):
        previous = deepcopy(self.evidence)
        for mutation in ("missing", "wrong_revision", "wrong_baseline", "failed", "unit", "reused"):
            with self.subTest(mutation=mutation), self.assertRaises(ValueError):
                observed = deepcopy(previous)
                row = observed["evidence"]["functional_red_green"]
                if mutation == "missing":
                    del observed["evidence"]["functional_red_green"]
                elif mutation == "wrong_revision":
                    row["revision"] = "2" * 40
                elif mutation == "wrong_baseline":
                    observed["baseline"]["version"] = "99"
                elif mutation == "failed":
                    row["status"] = "FAIL"
                elif mutation == "unit":
                    row["kind"] = "unit"
                else:
                    row["sha256"] = observed["evidence"]["functional_loopback"]["sha256"]
                    row["path"] = observed["evidence"]["functional_loopback"]["path"]
                self.generate(producer=Mock(return_value=(observed, "fixture")))
        (self.root / "functional_red_green").write_text("tampered", encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "evidence_not_verified"):
            self.generate(producer=self.producer)


class ReviewedToolingTests(unittest.TestCase):
    """Comprueba la frontera de revisión mediante commits Git reales."""

    def setUp(self):
        from verify_qualification_gate import require_reviewed_tooling
        self.check = require_reviewed_tooling
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.git("init", "-q")
        self.git("config", "user.name", "Fixture")
        self.git("config", "user.email", "fixture@example.invalid")
        self.policy = self.root / "build/roku-only/qualification_gate.json"
        self.policy.parent.mkdir(parents=True)
        self.initial = {"schema": "fixture", "admission": None}
        self.policy.write_text(json.dumps(self.initial))
        self.recipe = self.root / "recipe.py"
        self.recipe.write_text("original")
        self.reviewed = self.commit("Reviewed")
        self.policy.write_text(json.dumps(self.initial | {"admission": {"fixture": True}}))
        self.authority = self.commit("Authority")

    def git(self, *args):
        return subprocess.run(["git", *args], cwd=self.root, check=True,
                              capture_output=True).stdout

    def commit(self, title):
        self.git("add", ".")
        self.git("commit", "-qm", title)
        return self.git("rev-parse", "HEAD").decode().strip()

    def test_inner_only_accepts_exact_reviewed_tooling(self):
        self.git("checkout", "-q", "--detach", self.reviewed)
        self.assertEqual(self.check(self.git, self.reviewed, "inner"), self.reviewed)
        self.git("checkout", "-q", "--detach", self.authority)
        with self.assertRaises(ValueError):
            self.check(self.git, self.reviewed, "inner")

    def test_outer_accepts_only_immediate_policy_child(self):
        self.assertEqual(self.check(self.git, self.reviewed, "outer"), self.authority)
        self.recipe.write_text("altered")
        self.commit("Change executable")
        with self.assertRaises(ValueError):
            self.check(self.git, self.reviewed, "outer")

    def test_outer_rejects_policy_changes_beyond_admission(self):
        self.git("checkout", "-q", "--detach", self.reviewed)
        self.policy.write_text(json.dumps({"schema": "changed", "admission": {"fixture": True}}))
        self.commit("Changed policy")
        with self.assertRaises(ValueError):
            self.check(self.git, self.reviewed, "outer")

    def test_outer_rejects_recipe_changes_in_authority_commit(self):
        self.git("checkout", "-q", "--detach", self.reviewed)
        self.policy.write_text(json.dumps(self.initial | {"admission": {"fixture": True}}))
        self.recipe.write_text("altered")
        self.commit("Changed recipe")
        with self.assertRaises(ValueError):
            self.check(self.git, self.reviewed, "outer")

    def test_invalid_review_pin_is_denied(self):
        for revision in ("HEAD", "0" * 40, "missing"):
            with self.subTest(revision=revision), self.assertRaises(ValueError):
                self.check(self.git, revision, "outer")

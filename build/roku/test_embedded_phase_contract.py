"""Prueba separación de fases con dobles del Quality Gate y contratos en memoria."""

from copy import deepcopy
from hashlib import sha256
import json
from pathlib import Path
import unittest
from unittest.mock import patch

from embedded_phase_contract import verify_embedded_phase
from embedded_source_assembly import FIXTURE_PAYLOAD
from embedded_archive_guard import HOST_MEMBERS, NESTED_REQUIRED
from library_provider import MANIFEST_PATH, ROOT_PATH
from embedded_source_preflight import bind_preflight


class EmbeddedPhaseContractTest(unittest.TestCase):
    def setUp(self):
        self.revision = "1" * 40
        self.evidence = Path("fixture-evidence-not-opened.json")
        revision = self.revision
        flags = dict(package_generated=False, staging_written=False, deploy=False,
                     physical="NOT_RUN", runtime="NOT_RUN")
        common = dict(flags, compile="PASS", source_revision=revision,
                      brighterscript="0.73.9", node="22.16.0", lock_sha256="a" * 64,
                      compile_profile_sha256="b" * 64)
        host = dict(common, scope="roku_bootstrap_host_source_compile", project="xupertv-app",
                    entry_scene="BootstrapScene", library_archive_present=False, entry_transform="identity",
                    tracked_main_sha256="d" * 64, compiled_main_sha256="d" * 64, manifest_sha256="d" * 64)
        library = dict(common, scope="roku_library_project_source_compile", project="xupertv-lib",
                       manifest_sha256="e" * 64, library_root_sha256="f" * 64)
        provider = dict(scope="roku_library_provider_source_proof", source_revision=revision,
                        provider="XuperTVLib", qualified_root="XuperTVLib:LibraryRoot", rsg_version="1.3",
                        package_generated=False, runtime="NOT_RUN",
                        files={MANIFEST_PATH: "e" * 64, ROOT_PATH: "f" * 64})
        app_members = {name: {"bytes": 12, "sha256": "d" * 64} for name in HOST_MEMBERS}
        lib_members = {name: {"bytes": 13, "sha256": "e" * 64} for name in NESTED_REQUIRED}
        self.source_plan = dict(
            scope="roku_embedded_source_assembly_simulation", source_revision=revision, version="2.0.57",
            entry_scene="BootstrapScene", local_library_uri="pkg:/lib/xupertv-lib.zip",
            library_payload="SYNTHETIC_ONLY_NOT_ZIP", library_archive_present=False,
            package_generated=False, runtime="NOT_RUN", authorization="NOT_CONFERRED",
            source_preflight=bind_preflight(revision, provider, host, library, bootstrap_identity=True),
            planned_source_inventories={"xupertv-app": app_members, "xupertv-lib": lib_members},
            planned_library_provider_files={MANIFEST_PATH: "e" * 64, ROOT_PATH: "e" * 64},
            member_sha256={"lib/xupertv-lib.zip": sha256(FIXTURE_PAYLOAD).hexdigest()},
        )
        self.plan_bytes = json.dumps(self.source_plan).encode()
        self.recipe_bytes = b"opaque recipe fixture; not executable"
        self.inner = dict(profile="embedded-roku", phase="inner", revision=self.revision,
                          version="2.0.57", source_plan_sha256=sha256(self.plan_bytes).hexdigest(),
                          recipe_sha256=sha256(self.recipe_bytes).hexdigest())
        self.outer = dict(self.inner, phase="outer", library_slot="pkg:/lib/xupertv-lib.zip",
                          library_sha256="c" * 64)

    def verify(self, record, phase, *, raw=None, revision=None, **observed):
        if raw is None:
            raw = json.dumps(record).encode()
        observed.setdefault("observed_source_plan", self.plan_bytes)
        observed.setdefault("observed_recipe", self.recipe_bytes)
        return verify_embedded_phase(raw, expected_phase=phase, **observed,
                                     revision=self.revision if revision is None else revision,
                                     gate_evidence=self.evidence)

    def test_delegates_exact_raw_digest_without_returning_an_authority_token(self):
        raw = (json.dumps(self.inner, indent=2) + "\r\n").encode()
        with patch("embedded_phase_contract.require_roku_gate") as gate:
            self.assertIsNone(self.verify(self.inner, "inner", raw=raw))
        gate.assert_called_once_with(self.evidence, self.revision, sha256(raw).hexdigest())

    def test_inner_decision_cannot_authorize_the_outer_phase(self):
        inner_digest = sha256(json.dumps(self.inner).encode()).hexdigest()

        def only_inner(_evidence, _revision, digest):
            if digest != inner_digest:
                raise ValueError("Contract digest not adjudicated")

        with patch("embedded_phase_contract.require_roku_gate", side_effect=only_inner) as gate:
            self.verify(self.inner, "inner")
            with self.assertRaisesRegex(ValueError, "phase"):
                self.verify(self.inner, "outer")
            self.assertEqual(gate.call_count, 1)
            with self.assertRaisesRegex(ValueError, "not adjudicated"):
                self.verify(self.outer, "outer")
            self.assertEqual(gate.call_count, 2)

    def test_outer_delegation_uses_the_outer_digest_and_rejects_valid_shape_duplicates(self):
        raw = json.dumps(self.outer).encode()
        duplicated = b'{"phase":"inner",' + raw[1:]
        with patch("embedded_phase_contract.require_roku_gate") as gate:
            with self.assertRaisesRegex(ValueError, "Duplicate"):
                self.verify(self.outer, "outer", raw=duplicated)
            gate.assert_not_called()
            self.assertIsNone(self.verify(self.outer, "outer", raw=raw))
            gate.assert_called_once_with(self.evidence, self.revision, sha256(raw).hexdigest())

    def test_gate_denial_is_not_converted_to_success(self):
        with patch("embedded_phase_contract.require_roku_gate", side_effect=ValueError("Denied")):
            with self.assertRaisesRegex(ValueError, "Denied"):
                self.verify(self.inner, "inner")

    def test_rejects_invalid_envelope_before_delegation(self):
        cases = (
            (dict(self.inner, profile="owned-roku"), "inner"),
            (dict(self.inner, revision="2" * 40), "inner"),
            (dict(self.inner, phase="preview"), "preview"),
            (dict(self.inner, version="2.0.057"), "inner"),
            (dict(self.inner, source_plan_sha256="0" * 64), "inner"),
            (dict(self.inner, admitted=True), "inner"),
            (dict(self.inner, library_sha256="c" * 64), "inner"),
            (dict(self.outer, library_slot="pkg:/other.zip"), "outer"),
            (dict(self.outer, library_sha256=sha256(FIXTURE_PAYLOAD).hexdigest()), "outer"),
            (dict(self.outer, library_sha256="0" * 64), "outer"),
            ({key: value for key, value in self.outer.items() if key != "library_sha256"}, "outer"),
        )
        with patch("embedded_phase_contract.require_roku_gate") as gate:
            for record, phase in cases:
                with self.subTest(phase=phase, record=record), self.assertRaises(ValueError):
                    self.verify(record, phase)
            for raw in (b"[]", b'{"phase":"outer","phase":"inner"}', b"\xff"):
                with self.subTest(raw=raw), self.assertRaises(ValueError):
                    self.verify(None, "inner", raw=raw)
            gate.assert_not_called()

    def test_wrong_observed_bytes_stop_before_delegate(self):
        with patch("embedded_phase_contract.require_roku_gate") as gate:
            for label, plan, recipe in (("source", self.plan_bytes + b"\n", self.recipe_bytes),
                                 ("recipe", self.plan_bytes, self.recipe_bytes + b"!")):
                with self.subTest(label=label), self.assertRaisesRegex(ValueError, "pin differs"):
                    self.verify(self.inner, "inner", observed_source_plan=plan, observed_recipe=recipe)
            gate.assert_not_called()

    def test_adjudicated_digest_alone_does_not_validate_source_plan_structure(self):
        for mutation in ("revision", "version", "scope", "role", "missing-host",
                         "slot", "inventory-size", "provider"):
            plan = deepcopy(self.source_plan)
            if mutation == "revision":
                plan["source_revision"] = "2" * 40
            elif mutation == "version":
                plan["version"] = "2.0.56"
            elif mutation == "scope":
                plan["scope"] = "owned-roku"
            elif mutation == "role":
                plan["source_preflight"]["library_compile"]["project"] = "xupertv-app"
            elif mutation == "missing-host":
                del plan["planned_source_inventories"]["xupertv-app"]["manifest"]
            elif mutation == "slot":
                plan["planned_source_inventories"]["xupertv-app"]["lib/xupertv-lib.zip"] = {
                    "bytes": 1, "sha256": plan["member_sha256"]["lib/xupertv-lib.zip"],
                }
            elif mutation == "inventory-size":
                plan["planned_source_inventories"]["xupertv-lib"]["manifest"]["bytes"] = True
            else:
                plan["planned_library_provider_files"][ROOT_PATH] = "0" * 64
            raw = json.dumps(plan).encode()
            record = dict(self.inner, source_plan_sha256=sha256(raw).hexdigest())
            with self.subTest(mutation=mutation), patch("embedded_phase_contract.require_roku_gate") as gate:
                with self.assertRaises(ValueError):
                    self.verify(record, "inner", observed_source_plan=raw, observed_recipe=self.recipe_bytes)
                gate.assert_not_called()

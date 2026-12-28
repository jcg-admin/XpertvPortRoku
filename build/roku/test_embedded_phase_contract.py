"""Prueba separación de fases con dobles del Quality Gate y contratos en memoria."""

from hashlib import sha256
import json
from pathlib import Path
import unittest
from unittest.mock import patch

from embedded_phase_contract import verify_embedded_phase
from embedded_source_assembly import FIXTURE_PAYLOAD


class EmbeddedPhaseContractTest(unittest.TestCase):
    def setUp(self):
        self.revision = "1" * 40
        self.evidence = Path("fixture-evidence-not-opened.json")
        self.inner = dict(profile="embedded-roku", phase="inner", revision=self.revision,
                          version="2.0.57", source_plan_sha256="a" * 64, recipe_sha256="b" * 64)
        self.outer = dict(self.inner, phase="outer", library_slot="pkg:/lib/xupertv-lib.zip",
                          library_sha256="c" * 64)

    def verify(self, record, phase, *, raw=None, revision=None):
        if raw is None:
            raw = json.dumps(record).encode()
        return verify_embedded_phase(raw, expected_phase=phase,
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

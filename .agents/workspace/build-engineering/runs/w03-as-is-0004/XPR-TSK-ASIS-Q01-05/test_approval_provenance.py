"""Cualifica un modelo puro de identidad independiente de aprobación."""

import argparse
import hashlib
import json
import unittest


PLAN = 'a' * 64
RAW = json.dumps({'plan_sha256': PLAN, 'disposition': 'synthetic'}).encode()
EXPECTED = hashlib.sha256(RAW).hexdigest()
REPLACED = json.dumps(
    {'plan_sha256': PLAN, 'disposition': 'replacement'}
).encode()


def digest(raw: bytes) -> str:
    """Calcula la identidad de los bytes recibidos."""
    return hashlib.sha256(raw).hexdigest()


def reject_duplicate_keys(pairs: list) -> dict:
    """Interpreta un objeto JSON sin aceptar claves repetidas."""
    document = {}
    for key, value in pairs:
        if key in document:
            raise ValueError('duplicate')
        document[key] = value
    return document


def caller_model(raw, expected, inventory) -> bool:
    """Reproduce el modelo RED deliberadamente incompleto."""
    return json.loads(raw).get('plan_sha256') == inventory


def bound_model(raw, expected, inventory) -> bool:
    """Vincula bytes e inventario; no crea una fuente de autoridad."""
    if (
        not isinstance(raw, bytes) or not isinstance(expected, str)
        or digest(raw) != expected
    ):
        return False
    try:
        document = json.loads(raw, object_pairs_hook=reject_duplicate_keys)
    except (ValueError, TypeError):
        return False
    return (
        isinstance(document, dict)
        and document.get('plan_sha256') == inventory
    )


class ApprovalProvenanceTests(unittest.TestCase):
    """Conserva los cinco oráculos auténticos del modelo experimental."""

    model = staticmethod(bound_model)

    def test_matching_identity(self):
        """Acepta únicamente la identidad correspondiente del modelo."""
        self.assertTrue(self.model(RAW, EXPECTED, PLAN))

    def test_substituted_approval(self):
        """Rechaza los bytes sustituidos con el mismo inventario."""
        self.assertFalse(self.model(REPLACED, EXPECTED, PLAN))

    def test_wrong_inventory(self):
        """Rechaza otra vinculación de inventario."""
        self.assertFalse(self.model(RAW, EXPECTED, 'b' * 64))

    def test_missing_independent_digest(self):
        """Rechaza una identidad esperada ausente."""
        self.assertFalse(self.model(RAW, None, PLAN))

    def test_ambiguous_document(self):
        """Rechaza la interpretación de claves duplicadas."""
        raw = b'{"plan_sha256":"wrong","plan_sha256":"' + PLAN.encode() + b'"}'
        self.assertFalse(self.model(raw, digest(raw), PLAN))


def main() -> None:
    """Selecciona el modelo RED o GREEN conservando los mismos oráculos."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('model', choices=('red', 'green'))
    selected = parser.parse_args().model
    ApprovalProvenanceTests.model = staticmethod(
        caller_model if selected == 'red' else bound_model
    )
    suite = unittest.defaultTestLoader.loadTestsFromTestCase(
        ApprovalProvenanceTests
    )
    result = unittest.TextTestRunner(verbosity=2).run(suite)
    raise SystemExit(not result.wasSuccessful())


if __name__ == '__main__':
    main()

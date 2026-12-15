"""Modelo puro experimental: la identidad esperada no nace del llamador."""
import hashlib
import json
import unittest


def digest(raw):
    return hashlib.sha256(raw).hexdigest()


def unique(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError('duplicate')
        result[key] = value
    return result


def caller_model(raw, expected, inventory):
    # Modelo deliberadamente incompleto, no implementación institucional.
    return json.loads(raw).get('plan_sha256') == inventory


def bound_model(raw, expected, inventory):
    # La procedencia independiente es una precondición externa al modelo.
    if not isinstance(raw, bytes) or not isinstance(expected, str) or digest(raw) != expected:
        return False
    try:
        document = json.loads(raw, object_pairs_hook=unique)
    except (ValueError, TypeError):
        return False
    return isinstance(document, dict) and document.get('plan_sha256') == inventory


class Contract(unittest.TestCase):
    def test_matching_identity(self):
        self.assertTrue(MODEL(RAW, EXPECTED, PLAN))

    def test_substituted_approval(self):
        self.assertFalse(MODEL(REPLACED, EXPECTED, PLAN))

    def test_wrong_inventory(self):
        self.assertFalse(MODEL(RAW, EXPECTED, 'b' * 64))

    def test_missing_independent_digest(self):
        self.assertFalse(MODEL(RAW, None, PLAN))

    def test_ambiguous_document(self):
        raw = b'{"plan_sha256":"wrong","plan_sha256":"' + PLAN.encode() + b'"}'
        self.assertFalse(MODEL(raw, digest(raw), PLAN))


PLAN = 'a' * 64
RAW = json.dumps({'plan_sha256': PLAN, 'disposition': 'synthetic'}).encode()
EXPECTED = digest(RAW)
REPLACED = json.dumps({'plan_sha256': PLAN, 'disposition': 'replacement'}).encode()
if __name__ == '__main__':
    import sys
    MODEL = caller_model if sys.argv[1] == 'red' else bound_model
    result = unittest.TextTestRunner(verbosity=2).run(unittest.defaultTestLoader.loadTestsFromTestCase(Contract))
    sys.exit(not result.wasSuccessful())

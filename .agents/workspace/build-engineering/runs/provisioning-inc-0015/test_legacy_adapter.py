"""Compatibilidad explícita, sin fallback automático de recepción."""
import hashlib
import json
import unittest

from legacy_adapter import normalize_legacy
from test_receipt_identity import ac


class MigrationContract(unittest.TestCase):
    def setUp(self):
        self.plan = {'required_unique': 1, 'entries': [{'file': 'a'}],
                     'lots': {'fixture': {'files': ['a']}}}

    def migrate(self):
        raw = json.dumps(self.plan).encode()
        return normalize_legacy(raw, hashlib.sha256(raw).hexdigest())

    def test_historical_fixture(self):
        result = self.migrate()
        self.assertEqual(ac.selected(result, ['fixture']), result['entries'])
        self.assertEqual(result['entries'][0]['lots'], ['fixture'])
        self.assertEqual(result['lots']['fixture']['count'], 1)

    def test_wrong_digest(self):
        with self.assertRaises(ValueError):
            normalize_legacy(json.dumps(self.plan).encode(), '0' * 64)

    def test_mixed_schema(self):
        self.plan['lots']['fixture']['count'] = 1
        with self.assertRaises(ValueError):
            self.migrate()

    def test_orphan(self):
        self.plan['lots']['fixture']['files'] = []
        with self.assertRaises(ValueError):
            self.migrate()

    def test_duplicate_membership(self):
        self.plan['lots']['fixture']['files'] = ['a', 'a']
        with self.assertRaises(ValueError):
            self.migrate()

    def test_duplicate_keys(self):
        raw = b'{"required_unique":1,"required_unique":2}'
        with self.assertRaisesRegex(ValueError, 'duplicada'):
            normalize_legacy(raw, hashlib.sha256(raw).hexdigest())

    def test_unknown_member(self):
        self.plan['lots']['fixture']['files'] = ['unknown']
        with self.assertRaises(ValueError):
            self.migrate()


if __name__ == '__main__':
    unittest.main(verbosity=2)

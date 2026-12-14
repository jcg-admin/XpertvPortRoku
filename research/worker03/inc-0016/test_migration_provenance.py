"""Pruebas de linaje de migración con autoridad ficticia independiente."""
import hashlib
import json
import os
import sys
import unittest
from migration_provenance import migrate

sys.path.insert(0, os.environ['XPR_TEST_TOOLCHAIN'])
from acquire_x02 import selected


class ProvenanceTests(unittest.TestCase):
    def setUp(self):
        self.raw = json.dumps({'required_unique': 1, 'entries': [
            {'file': 'a', 'hashes': {'sha256': hashlib.sha256(b'a').hexdigest()}}],
            'lots': {'fixture': {'files': ['a']}}}).encode()
        self.authority = json.dumps({'id': 'SYNTHETIC-FIXTURE-001',
            'purpose': 'experimental_fixture_migration',
            'original_sha256': hashlib.sha256(self.raw).hexdigest()}).encode()
        self.expected = hashlib.sha256(self.authority).hexdigest()

    def run_migration(self, raw=None, authority=None):
        return migrate(raw or self.raw, authority or self.authority,
                       self.expected, selected)

    def test_exact_lineage_and_reproducible_derivation(self):
        original, derived, source, record = self.run_migration()
        self.assertEqual(original, self.raw)
        self.assertEqual(source, self.authority)
        self.assertEqual(record['original_sha256'], hashlib.sha256(original).hexdigest())
        self.assertEqual(record['derived_sha256'], hashlib.sha256(derived).hexdigest())
        self.assertEqual(record['authority_sha256'], self.expected)
        self.assertEqual(record['state'], 'experimental_only_no_operation_admission')
        self.assertEqual(self.run_migration(), (original, derived, source, record))

    def test_changed_source_rejected(self):
        with self.assertRaises(ValueError):
            self.run_migration(authority=self.authority + b' ')

    def test_changed_original_rejected(self):
        with self.assertRaises(ValueError):
            self.run_migration(raw=self.raw + b' ')

    def test_wrong_purpose_rejected(self):
        wrong = self.authority.replace(b'experimental_fixture_migration', b'normal_installation')
        with self.assertRaises(ValueError):
            migrate(self.raw, wrong, hashlib.sha256(wrong).hexdigest(), selected)


if __name__ == '__main__':
    unittest.main(verbosity=2)

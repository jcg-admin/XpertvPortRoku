"""Pruebas de recepción parcial, sin instalar distribuciones reales."""
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from acquire_x02 import selected, verify
from offline_provision import check_lot, PLAN


class LotTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.a = b'fixture-a'
        self.b = b'fixture-b'
        self.h = hashlib.sha256(self.a).hexdigest()
        self.plan = {'required_unique': 2, 'entries': [
            {'file': 'a', 'hashes': {'sha256': self.h}},
            {'file': 'b', 'hashes': {'sha256': hashlib.sha256(self.b).hexdigest()}}],
            'lots': {'first': {'files': ['a']}, 'second': {'files': ['b']}}}
        self.approval = {'plan_sha256': 'plan', 'entries': {'a': {
            'sha256': self.h, 'disposition': 'approved_for_internal_use',
            'license': 'fixture', 'notice_reference': 'fixture'}}}
        (self.root / 'a').write_bytes(self.a)

    def tearDown(self):
        self.tmp.cleanup()

    def check(self, lot='first'):
        return check_lot(self.plan, lot, self.root, self.approval, 'plan')

    def test_complete_consumer_without_global_completion(self):
        self.assertEqual(len(self.check()), 1)
        self.assertIsNone(verify(selected(self.plan, ['second'])[0], self.root))

    def test_aggregate_population_preserved(self):
        self.assertEqual(len(selected(self.plan, ['all'])), 2)

    def test_missing_consumer_rejected(self):
        with self.assertRaisesRegex(ValueError, 'Falta'):
            self.check('second')

    def test_bad_hash_rejected(self):
        (self.root / 'a').write_bytes(b'bad')
        with self.assertRaisesRegex(ValueError, 'Identidad'):
            self.check()

    def test_license_not_approved(self):
        self.approval['entries']['a']['disposition'] = 'pending'
        with self.assertRaisesRegex(ValueError, 'Licencia'):
            self.check()

    def test_wrong_approval_hash(self):
        self.approval['entries']['a']['sha256'] = '0' * 64
        with self.assertRaisesRegex(ValueError, 'Licencia'):
            self.check()

    def test_wrong_plan_identity(self):
        self.approval['plan_sha256'] = 'other'
        with self.assertRaisesRegex(ValueError, 'inventario'):
            self.check()

    def test_symlink_rejected(self):
        (self.root / 'a').rename(self.root / 'real')
        (self.root / 'a').symlink_to(self.root / 'real')
        with self.assertRaisesRegex(ValueError, 'simbólico'):
            self.check()

    def test_actual_plan_union(self):
        plan = json.loads(PLAN.read_bytes())
        names = {r['file'] for r in selected(plan, ['all'])}
        union = {f for g in plan['lots'].values() for f in g['files']}
        self.assertEqual(names, union)
        self.assertEqual(len(names), 287)
        self.assertEqual(len(set(plan['lots']['brs']['files']) &
                             set(plan['lots']['bsc']['files'])), 28)


if __name__ == '__main__':
    unittest.main()

"""Ensayos de consistencia del recibo con archivos sintéticos privados."""
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

MODULE = Path(os.environ['XPR_TEST_RECEIVER']).resolve()
SPEC = importlib.util.spec_from_file_location('receiver', MODULE)
ac = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(ac)


def digest(data):
    return hashlib.sha256(data).hexdigest()


class ReceiptIdentity(unittest.TestCase):
    def run_case(self, variant):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            original = b'original fixture'
            (root / 'a').write_bytes(original)
            plan = {'required_unique': 1, 'entries': [
                {'file': 'a', 'lots': ['fixture'],
                 'hashes': {'sha256': digest(original)}}],
                'lots': {'fixture': {'files': ['a'], 'count': 1}}}
            source = root / 'plan.json'
            raw = json.dumps(plan).encode()
            source.write_bytes(raw)
            receipt = root / 'receipt.json'
            verify = ac.verify
            calls = []

            def probe(row, payload):
                result = verify(row, payload)
                calls.append(row['file'])
                if variant == 'changed':
                    plan['entries'][0]['hashes']['sha256'] = '0' * 64
                    source.write_bytes(json.dumps(plan).encode())
                elif variant == 'deleted':
                    source.unlink()
                return result

            argv = ['acquire_x02.py', str(source), str(root), 'verify',
                    'fixture', '--report', str(receipt)]
            with patch.object(ac, 'verify', side_effect=probe), \
                    patch.object(sys, 'argv', argv):
                if variant == 'stable':
                    self.assertEqual(ac.main(), 0)
                else:
                    with self.assertRaisesRegex(ValueError, 'Inventario modificado'):
                        ac.main()
            self.assertEqual(calls, ['a'])
            self.assertEqual((root / 'a').read_bytes(), original)
            if variant == 'stable':
                report = json.loads(receipt.read_bytes())
                self.assertEqual(report['verified'], 1)
                self.assertEqual(report['plan_sha256'], digest(raw))
                self.assertEqual(report['installation'], 'not_executed')
            else:
                self.assertFalse(receipt.exists())

    def test_stable_snapshot(self):
        self.run_case('stable')

    def test_changed_plan_no_positive_receipt(self):
        self.run_case('changed')

    def test_removed_plan_no_positive_receipt(self):
        self.run_case('deleted')


if __name__ == '__main__':
    unittest.main(verbosity=2)

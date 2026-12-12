"""Contratos de recepción de archivos; se emplean exclusivamente fixtures."""
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from offline_inventory import inventory, verify


class ReceiptTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.payload = b'X02 synthetic fixture\n'
        self.rows = [{'file': 'npm/fixture.tgz', 'required': True,
                      'hashes': {'sha512': hashlib.sha512(self.payload).hexdigest(),
                                 'sha256': hashlib.sha256(self.payload).hexdigest()},
                      'size': len(self.payload)}]
        (self.root / 'npm').mkdir()

    def receipt(self):
        return verify(self.rows, self.root)[0]['state']

    def test_missing(self):
        self.assertEqual(self.receipt(), 'missing')

    def test_matching(self):
        (self.root / 'npm/fixture.tgz').write_bytes(self.payload)
        self.assertEqual(self.receipt(), 'verified_bytes_only')

    def test_wrong_hash_same_size(self):
        (self.root / 'npm/fixture.tgz').write_bytes(b'x' * len(self.payload))
        self.assertEqual(self.receipt(), 'mismatch')

    def test_wrong_size(self):
        (self.root / 'npm/fixture.tgz').write_bytes(b'x')
        self.assertEqual(self.receipt(), 'mismatch')

    def test_symlink(self):
        target = self.root / 'other'
        target.write_bytes(self.payload)
        (self.root / 'npm/fixture.tgz').symlink_to(target)
        self.assertEqual(self.receipt(), 'unsafe_path')

    def test_optional_not_required(self):
        self.rows[0]['required'] = False
        self.assertEqual(verify(self.rows, self.root), [])

    def test_parent_symlink(self):
        (self.root / 'npm').rmdir()
        (self.root / 'other').mkdir()
        (self.root / 'other/fixture.tgz').write_bytes(self.payload)
        (self.root / 'npm').symlink_to(self.root / 'other')
        self.assertEqual(self.receipt(), 'unsafe_path')

    def test_inventory_lock_coverage(self):
        root = Path(__file__).resolve().parents[5]
        rows = inventory(root)
        self.assertEqual(len(rows), 294)
        self.assertEqual(sum(r['required'] for r in rows), 287)
        self.assertEqual(sum(len(r.get('uses', [])) for r in rows), 291)
        self.assertEqual(sum(r['kind'] == 'wheel' and r['required']
                             for r in rows), 35)
        self.assertEqual(rows, json.loads(Path(__file__).with_name(
            'acquisition-inventory.json').read_text()))


if __name__ == '__main__':
    unittest.main(verbosity=2)

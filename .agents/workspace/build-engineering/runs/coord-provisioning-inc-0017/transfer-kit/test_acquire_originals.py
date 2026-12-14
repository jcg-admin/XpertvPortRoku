import json
from pathlib import Path
import tempfile
import unittest
import zipfile

import acquire_originals as a


class ReceiptTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.path = self.root / 'fixture.whl'
        with zipfile.ZipFile(self.path, 'w') as z:
            z.writestr('fixture/LICENSE', 'synthetic')
        self.entry = {'file': self.path.name, 'size': self.path.stat().st_size,
                      'hashes': {'sha256': a.sha(self.path)}}

    def test_exact_original(self):
        self.assertEqual(a.verify_original(self.path, self.entry)['crc'], 'pass')

    def test_bad_size(self):
        with self.assertRaisesRegex(ValueError, 'Tamaño'):
            a.verify_original(self.path, dict(self.entry, size=0))

    def test_bad_digest(self):
        with self.assertRaisesRegex(ValueError, 'SHA-256'):
            a.verify_original(self.path, dict(self.entry, hashes={'sha256': '0'*64}))

    def test_bad_path(self):
        with self.assertRaises(ValueError):
            a.safe_path(self.root, '../fixture.whl')

    def test_package_recovery(self):
        plan = self.root / 'plan.json'
        plan.write_text('{}')
        receipt = self.root / 'receipt.json'
        receipt.write_text('{}')
        result = a.verify_original(self.path, self.entry)
        output = self.root / 'output.zip'
        digest = a.package(self.root, plan, receipt, [dict(result, file=self.path.name)], output)
        self.assertEqual(digest, a.sha(output))
        with zipfile.ZipFile(output) as z:
            self.assertEqual(z.read('payload/fixture.whl'), self.path.read_bytes())

    def test_plan_identity(self):
        p = Path(a.__file__).with_name('priority-originals.json')
        self.assertEqual(a.sha(p), a.PLAN_SHA256)
        self.assertEqual(len(json.loads(p.read_text())['entries']), 30)


if __name__ == '__main__':
    unittest.main()

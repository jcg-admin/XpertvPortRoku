"""Contratos sintéticos de interpretación inequívoca, sin adquisición."""
import copy
import hashlib
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, os.environ['XPR_TEST_TOOLCHAIN'])
import acquire_x02 as receiver


class JsonContract(unittest.TestCase):
    def setUp(self):
        self.plan = {
            'required_unique': 1,
            'entries': [{'file': 'a', 'lots': ['fixture'],
                         'hashes': {'sha256': hashlib.sha256(b'a').hexdigest()}}],
            'lots': {'fixture': {'files': ['a'], 'count': 1}},
        }

    def reject(self, raw):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / 'plan.json'
            source.write_bytes(raw)
            report = root / 'report.json'
            args = ['receiver', str(source), str(root), 'verify', 'fixture',
                    '--report', str(report)]
            with patch.object(sys, 'argv', args), \
                    patch.object(receiver, 'verify') as verify:
                with self.assertRaises(ValueError):
                    receiver.main()
                verify.assert_not_called()
            self.assertFalse(report.exists())

    def changed(self, action):
        plan = copy.deepcopy(self.plan)
        action(plan)
        self.reject(json.dumps(plan).encode())

    def test_duplicate_root(self):
        raw = json.dumps(self.plan).encode()
        self.reject(b'{"required_unique":999,' + raw[1:])

    def test_duplicate_nested(self):
        raw = json.dumps(self.plan).replace('"count": 1',
                                            '"count": 99, "count": 1')
        self.reject(raw.encode())

    def test_root_types(self):
        for raw in (b'[]', b'null', b'true', b'1', b'"fixture"'):
            with self.subTest(raw=raw):
                self.reject(raw)

    def test_required_boolean(self):
        self.changed(lambda p: p.update(required_unique=True))

    def test_count_boolean(self):
        self.changed(lambda p: p['lots']['fixture'].update(count=True))

    def test_entries_not_list(self):
        self.changed(lambda p: p.update(entries={'a': p['entries'][0]}))

    def test_file_not_string(self):
        self.changed(lambda p: p['entries'][0].update(file=[]))

    def test_lot_files_not_list(self):
        self.changed(lambda p: p['lots']['fixture'].update(files='a'))

    def test_lots_not_object(self):
        self.changed(lambda p: p.update(lots=[]))

    def test_count_inconsistent(self):
        self.changed(lambda p: p['lots']['fixture'].update(count=2))

    def test_inconsistent_membership(self):
        self.changed(lambda p: p['entries'][0].update(lots=['other']))

    def test_duplicate_file_entries(self):
        self.changed(lambda p: p['entries'].append(p['entries'][0]))

    def test_nonfinite_json(self):
        raw = json.dumps(self.plan).encode()
        self.reject(b'{"extra":NaN,' + raw[1:])

    def test_hashes_not_object(self):
        self.changed(lambda p: p['entries'][0].update(hashes=True))

    def test_nominal(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / 'plan.json'
            raw = json.dumps(self.plan).encode()
            source.write_bytes(raw)
            (root / 'a').write_bytes(b'a')
            report = root / 'report.json'
            with patch.object(sys, 'argv', ['receiver', str(source),
                              str(root), 'verify', 'fixture', '--report',
                              str(report)]):
                self.assertEqual(receiver.main(), 0)
            data = json.loads(report.read_bytes())
            self.assertEqual(data['plan_sha256'], hashlib.sha256(raw).hexdigest())
            self.assertEqual(data['verified'], 1)
            self.assertEqual(data['license_approval'], 'not_granted')


if __name__ == '__main__':
    unittest.main(verbosity=2)

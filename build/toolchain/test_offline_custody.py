"""Pruebas dirigidas a los controles de custodia conciliados con W03."""
import hashlib
import json
from pathlib import Path
import tempfile
import unittest
import zipfile

import offline_provision as op


class CustodyTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.payload = self.root / 'payload'
        self.payload.mkdir()
        self.data = b'original-fixture'
        self.digest = hashlib.sha256(self.data).hexdigest()
        self.row = {'file': 'binary/fixture', 'hashes': {'sha256': self.digest}}
        self.original = self.payload / self.row['file']
        self.original.parent.mkdir()
        self.original.write_bytes(self.data)
        self.plan = {'required_unique': 1, 'entries': [self.row],
                     'lots': {'fixture': {'files': [self.row['file']]}}}
        self.approval = {'plan_sha256': 'plan', 'entries': {self.row['file']: {
            'sha256': self.digest, 'license': 'synthetic',
            'notice_reference': 'synthetic',
            'disposition': 'approved_for_internal_use'}}}
        self.approval_path = self.root / 'approval.json'
        self.approval_path.write_text(json.dumps(self.approval))
        self.approval_hash = hashlib.sha256(self.approval_path.read_bytes()).hexdigest()

    def tearDown(self):
        self.temp.cleanup()

    def test_exact_external_approval_identity(self):
        self.assertEqual(op.load_approval(self.approval_path, self.approval_hash),
                         self.approval)

    def test_wrong_external_approval_identity(self):
        with self.assertRaisesRegex(ValueError, 'Identidad de adjudicación'):
            op.load_approval(self.approval_path, '0' * 64)

    def test_stage_independent_of_original(self):
        with op.verified_stage(self.plan, 'fixture', self.payload,
                               self.approval, 'plan') as stage:
            self.original.write_bytes(b'changed-after-stage')
            self.assertEqual((stage / self.row['file']).read_bytes(), self.data)
        self.assertFalse(stage.exists())

    def test_stage_rejects_changed_original(self):
        self.original.write_bytes(b'bad')
        with self.assertRaisesRegex(ValueError, 'Identidad'):
            with op.verified_stage(self.plan, 'fixture', self.payload,
                                   self.approval, 'plan'):
                self.fail('No se debe admitir una distribución alterada')

    def test_net48_reference_required(self):
        package = self.root / 'net48.nupkg'
        with zipfile.ZipFile(package, 'w') as archive:
            archive.writestr('metadata.nuspec', 'fixture')
        with self.assertRaisesRegex(ValueError, 'referencias net48'):
            op.verify_net48(package)

    def test_net48_reference_present(self):
        package = self.root / 'net48.nupkg'
        with zipfile.ZipFile(package, 'w') as archive:
            archive.writestr('build/.NETFramework/v4.8/mscorlib.dll', b'fixture')
        op.verify_net48(package)


if __name__ == '__main__':
    unittest.main()

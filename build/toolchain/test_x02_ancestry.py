"""Contratos de custodia de rutas; sin acceso a red ni instalaciones."""
import hashlib
import os
from pathlib import Path
import tempfile
import unittest

from acquire_x02 import safe_path, verify
from offline_provision import verified_stage


class AncestryTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.base = Path(self.temp.name)
        self.root = self.base / 'real' / 'payload'
        self.root.mkdir(parents=True)
        self.original = self.root / 'fixture'
        self.data = b'original-synthetic'
        self.original.write_bytes(self.data)
        digest = hashlib.sha256(self.data).hexdigest()
        self.row = {'file': 'fixture', 'hashes': {'sha256': digest}}
        self.plan = {'required_unique': 1, 'entries': [self.row],
                     'lots': {'fixture': {'files': ['fixture']}}}
        self.approval = {'plan_sha256': 'plan', 'entries': {'fixture': {
            'sha256': digest, 'disposition': 'approved_for_internal_use',
            'license': 'synthetic', 'notice_reference': 'synthetic'}}}

    def tearDown(self):
        self.temp.cleanup()

    def test_real_path_accepted(self):
        self.assertEqual(verify(self.row, self.root)['size_bytes'],
                         len(self.data))

    def test_root_symlink_rejected(self):
        alias = self.base / 'alias'
        alias.symlink_to(self.root, target_is_directory=True)
        with self.assertRaisesRegex(ValueError, 'simbólico'):
            verify(self.row, alias)

    def test_ancestor_above_root_rejected(self):
        alias = self.base / 'alias'
        alias.symlink_to(self.root.parent, target_is_directory=True)
        with self.assertRaisesRegex(ValueError, 'simbólico'):
            verify(self.row, alias / 'payload')

    def test_dangling_ancestor_rejected(self):
        alias = self.base / 'alias'
        alias.symlink_to(self.base / 'missing', target_is_directory=True)
        with self.assertRaisesRegex(ValueError, 'simbólico'):
            verify(self.row, alias / 'payload')

    def test_nested_symlink_rejected(self):
        alias = self.root / 'alias'
        alias.symlink_to(self.root.parent, target_is_directory=True)
        with self.assertRaisesRegex(ValueError, 'simbólico'):
            safe_path(self.root, 'alias/payload/fixture')

    def test_root_traversal_rejected(self):
        with self.assertRaisesRegex(ValueError, 'Ruta'):
            safe_path(self.root / '..' / 'payload', 'fixture')

    def test_noncanonical_file_path_rejected(self):
        for name in ('./fixture', 'a//fixture', '.', ''):
            with self.subTest(name=name):
                with self.assertRaisesRegex(ValueError, 'Ruta'):
                    safe_path(self.root, name)

    def test_stage_rejects_ancestral_alias(self):
        alias = self.base / 'alias'
        alias.symlink_to(self.root.parent, target_is_directory=True)
        with self.assertRaisesRegex(ValueError, 'simbólico'):
            with verified_stage(self.plan, 'fixture', alias / 'payload',
                                self.approval, 'plan'):
                self.fail('No debe utilizarse una ruta ancestral enlazada')

    def test_stage_contains_only_selected_originals(self):
        (self.root / 'extra').write_bytes(b'not-authorized')
        with verified_stage(self.plan, 'fixture', self.root,
                            self.approval, 'plan') as stage:
            self.assertEqual({p.name for p in stage.iterdir()}, {'fixture'})
            self.assertEqual(stage.stat().st_mode & 0o777, 0o700)

    def test_special_file_rejected(self):
        self.original.unlink()
        os.mkfifo(self.original)
        with self.assertRaisesRegex(ValueError, 'regular'):
            verify(self.row, self.root)

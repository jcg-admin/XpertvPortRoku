"""Contratos de recepción por lote sin originales privados."""
import hashlib
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from provisioning import select, receive, approve, check_tags, install_node, verify_locks


class BatchTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.rows = [{'file': f'npm/{x}.tgz', 'required': True,
                      'hashes': {'sha256': hashlib.sha256(x.encode()).hexdigest()},
                      'size': 1, 'kind': 'npm', 'uses': []} for x in 'ab']
        self.groups = {'brs': ['npm/a.tgz'], 'bsc': ['npm/b.tgz']}
        (self.root / 'npm').mkdir()
        (self.root / 'npm/a.tgz').write_bytes(b'a')

    def test_independent(self):
        rows = select(self.rows, self.groups, 'brs')
        self.assertEqual(receive(rows, self.root)[0]['state'],
                         'verified_bytes_only')

    def test_global_incomplete(self):
        with self.assertRaises(ValueError):
            receive(select(self.rows, self.groups, 'all'), self.root)

    def test_unknown(self):
        with self.assertRaises(ValueError):
            select(self.rows, self.groups, 'other')

    def test_duplicate(self):
        self.groups['brs'] *= 2
        with self.assertRaises(ValueError):
            select(self.rows, self.groups, 'brs')

    def test_missing_coverage(self):
        self.groups['brs'] = []
        with self.assertRaises(ValueError):
            select(self.rows, self.groups, 'brs')

    def test_wrong_bytes(self):
        (self.root / 'npm/a.tgz').write_bytes(b'b')
        with self.assertRaises(ValueError):
            receive(select(self.rows, self.groups, 'brs'), self.root)

    def test_parent_symlink(self):
        (self.root / 'npm/a.tgz').unlink()
        (self.root / 'npm').rmdir()
        (self.root / 'else').mkdir()
        (self.root / 'else/a.tgz').write_bytes(b'a')
        (self.root / 'npm').symlink_to(self.root / 'else')
        with self.assertRaises(ValueError):
            receive(select(self.rows, self.groups, 'brs'), self.root)

    def test_approval_must_cover_bytes(self):
        result = receive(select(self.rows, self.groups, 'brs'), self.root)
        with self.assertRaises(ValueError):
            approve(result, {})
        with self.assertRaises(ValueError):
            approve(result, {'npm/a.tgz': {'sha256': '0'*64,
                     'license_disposition': 'authorized_install',
                     'license': 'MIT', 'notice': 'fixture'}})

    def test_approved(self):
        result = receive(select(self.rows, self.groups, 'brs'), self.root)
        approve(result, {'npm/a.tgz': {'sha256': result[0]['sha256'],
                'license_disposition': 'authorized_install',
                'license': 'MIT', 'notice': 'fixture'}})

    def test_changed_lock(self):
        path = self.root/'npm/a.tgz'
        identities = {'npm/a.tgz': hashlib.sha256(b'a').hexdigest()}
        verify_locks(self.root, identities)
        path.write_bytes(b'b')
        with self.assertRaises(ValueError):
            verify_locks(self.root, identities)

    def test_node_commands_offline(self):
        folder = self.root / 'locks/brs'
        folder.mkdir(parents=True)
        (folder/'package.json').write_text('{}')
        (folder/'package-lock.json').write_text('{}')
        with patch('provisioning.run') as run:
            install_node('brs', self.root/'locks', self.root/'new',
                         self.root, self.rows[:1])
        commands = [call.args[0] for call in run.call_args_list]
        self.assertTrue(all('--offline' in c for c in commands
                            if c[0] == 'npm'))
        self.assertTrue(any('ci' in c for c in commands))
        self.assertEqual((self.root/'new/.xpr/package-lock.json').read_text(), '{}')


if __name__ == '__main__':
    unittest.main(verbosity=2)

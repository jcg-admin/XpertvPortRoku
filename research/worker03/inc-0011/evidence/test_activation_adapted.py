"""Contratos de activación vinculada y selección independiente."""
import hashlib
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
import native_activation as target


class ActivationTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.cli = self.root/'node_modules/.bin/brs'
        self.cli.parent.mkdir(parents=True)
        self.cli.write_bytes(b'cli fixture')
        self.cli.chmod(0o700)
        self.node = self.root/'node'
        self.node.write_bytes(b'node fixture')
        self.node.chmod(0o700)
        (self.root/'package.json').write_text('{}')
        (self.root/'package-lock.json').write_text('{}')
        self.record = {'disposition': 'qualified_for_activation',
            'profile_contract_sha256': target.PROFILE_CONTRACT_SHA256,
            'qualification_evidence_sha256': 'a'*64,
            'profile': target.OP_NODE, 'root': str(self.root),
            'executable': str(self.cli), 'executable_sha256': target.sha(self.cli),
            'node': str(self.node), 'node_sha256': target.sha(self.node),
            'version': '0.45.0',
            'installed_tree_sha256': target.node_tree_identity(self.root)['sha256']}

    def check(self):
        return target.exports({'activation': {'brs': self.record}})

    def test_operational_activation(self):
        with patch.object(target.subprocess, 'check_output', side_effect=['v22.16.0\n','brs 0.45.0\n']):
            result = self.check()
        self.assertIn('export BRS=', result)
        self.assertIn(str(self.cli), result)
        self.assertNotIn('export DOTNET_ROOT=', result)

    def test_discovery_only_is_not_activation(self):
        self.record['disposition'] = 'discovered'
        with self.assertRaisesRegex(ValueError, 'no cualificado'):
            self.check()

    def test_changed_binary_rejected(self):
        self.cli.write_bytes(b'changed')
        with self.assertRaisesRegex(ValueError, 'Identidad'):
            self.check()

    def test_wrong_cli_version(self):
        with patch.object(target.subprocess, 'check_output', side_effect=['v22.16.0\n','brs 0.44.0\n']):
            with self.assertRaisesRegex(ValueError, 'CLI incompatible'):
                self.check()

    def test_missing_functional_evidence(self):
        del self.record['qualification_evidence_sha256']
        with self.assertRaisesRegex(ValueError, 'evidencia funcional'):
            self.check()

    def test_legacy_only_selected_consumer(self):
        repo = self.root/'checkout'
        repo.mkdir()
        self.record['legacy_link'] = str(self.root/'.xpr')
        target.legacy_links({'activation': {'brs': self.record}}, repo)
        self.assertEqual((self.root/'.xpr').resolve(), self.root)
        self.assertFalse((self.root/'.roku-tools').exists())

    def test_legacy_does_not_replace_existing(self):
        repo = self.root/'checkout'
        repo.mkdir()
        self.record['legacy_link'] = str(self.root/'.xpr')
        (self.root/'.xpr').mkdir()
        with self.assertRaisesRegex(ValueError, 'preexistente'):
            target.legacy_links({'activation': {'brs': self.record}}, repo)
        self.assertTrue((self.root/'.xpr').is_dir())
        self.assertFalse((self.root/'.xpr').is_symlink())


if __name__ == '__main__':
    unittest.main()

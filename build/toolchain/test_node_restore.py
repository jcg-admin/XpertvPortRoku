"""Contratos de restauración privada y vinculación de la activación Node."""
import json
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import offline_provision as op
import native_activation as activation
import private_node_restore as private


class NodeRestoreTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.dest = self.root / 'installed'

    def test_manifest_covers_dependency_bytes(self):
        self.dest.mkdir()
        (self.dest / 'package.json').write_text('{}')
        (self.dest / 'package-lock.json').write_text('{}')
        p = self.dest / 'node_modules/pkg/index.js'
        p.parent.mkdir(parents=True)
        p.write_text('original')
        original = op.node_tree_identity(self.dest)['sha256']
        p.write_text('modified')
        self.assertNotEqual(original, op.node_tree_identity(self.dest)['sha256'])

    def test_manifest_rejects_escape(self):
        self.dest.mkdir()
        (self.dest / 'package.json').write_text('{}')
        (self.dest / 'package-lock.json').write_text('{}')
        p = self.dest / 'node_modules'
        p.mkdir()
        (p / 'escape').symlink_to('/etc/passwd')
        with self.assertRaises(ValueError):
            op.node_tree_identity(self.dest)

    def test_manifest_rejects_symlink_root(self):
        self.dest.mkdir()
        (self.dest / 'package.json').write_text('{}')
        (self.dest / 'package-lock.json').write_text('{}')
        (self.dest / 'node_modules').symlink_to(self.root)
        with self.assertRaises(ValueError):
            op.node_tree_identity(self.dest)

    def test_installed_graph_missing_required(self):
        self.dest.mkdir()
        (self.dest / 'package-lock.json').write_text(json.dumps({'packages': {
            '': {}, 'node_modules/x': {'version': '1'}}}))
        with self.assertRaisesRegex(ValueError, 'Falta'):
            op.installed_lock_graph(self.dest)

    def test_installed_graph_excludes_only_other_platform(self):
        self.dest.mkdir()
        (self.dest / 'package-lock.json').write_text(json.dumps({'packages': {
            '': {}, 'node_modules/x': {'version': '1'},
            'node_modules/opt': {'version': '2', 'optional': True, 'os': ['darwin']}}}))
        p = self.dest / 'node_modules/x'
        p.mkdir(parents=True)
        (p / 'package.json').write_text('{"version":"1"}')
        g = op.installed_lock_graph(self.dest)
        self.assertEqual(g['installed_lock_paths'], 1)
        self.assertEqual(g['excluded_optional'], ['node_modules/opt'])
        (p / 'package.json').write_text('{"version":"2"}')
        with self.assertRaisesRegex(ValueError, 'Versión'):
            op.installed_lock_graph(self.dest)

    def test_activation_rejects_missing_tree_before_cli(self):
        self.dest.mkdir()
        cli = self.dest / 'node_modules/.bin/brs'
        cli.parent.mkdir(parents=True)
        cli.write_text('fixture')
        node = self.root / 'node'
        node.write_text('fixture')
        record = dict(disposition='qualified_for_activation',
                      qualification_evidence_sha256='a'*64,
                      profile_contract_sha256=op.PROFILE_CONTRACT_SHA256,
                      profile=op.OP_NODE, root=str(self.dest),
                      executable=str(cli), executable_sha256=op.sha(cli),
                      node=str(node), node_sha256=op.sha(node), version='0.45.0')
        with patch.object(activation.subprocess, 'check_output') as run:
            with self.assertRaisesRegex(ValueError, 'árbol instalado'):
                activation.exports({'activation': {'brs': record}})
            run.assert_not_called()

    def test_npm_configurations_are_distinct_and_private(self):
        self.dest.mkdir()
        env = op.node_environment({'npm_config_force': 'true',
                                   'NODE_OPTIONS': '--require unsafe.js'}, self.dest)
        user, global_ = (Path(env[k]) for k in ('npm_config_userconfig',
                                               'npm_config_globalconfig'))
        self.assertNotEqual(user, global_)
        self.assertEqual(user.parent, self.dest)
        self.assertEqual(global_.parent, self.dest)
        self.assertEqual(user.read_bytes(), b'')
        self.assertEqual(global_.read_bytes(), b'')
        self.assertEqual(env['npm_config_force'], 'false')
        self.assertNotIn('NODE_OPTIONS', env)

    def test_receipt_scope_rejects_unadjudicated_digest(self):
        with self.assertRaisesRegex(ValueError, 'recibo no adjudicada'):
            private.restore('brs', self.root, self.root/'missing', '0'*64,
                            self.dest)
        self.assertFalse(self.dest.exists())

    def test_receipt_scope_rejects_other_lot(self):
        with self.assertRaisesRegex(ValueError, 'sólo cubre'):
            private.restore('dotnet_and_net48', self.root, self.root/'missing',
                            private.RECEIPT_SHA256, self.dest)
        self.assertFalse(self.dest.exists())

    def test_activation_rejects_changed_dependency_before_execution(self):
        self.dest.mkdir()
        cli = self.dest/'node_modules/.bin/brs'
        cli.parent.mkdir(parents=True)
        cli.write_text('fixture')
        node = self.root/'node'
        node.write_text('fixture')
        (self.dest/'package.json').write_text('{}')
        (self.dest/'package-lock.json').write_text('{}')
        dependency = self.dest/'node_modules/module.js'
        dependency.write_text('original')
        identity = op.node_tree_identity(self.dest)['sha256']
        record = dict(disposition='qualified_for_activation',
                      qualification_evidence_sha256='a'*64,
                      profile_contract_sha256=op.PROFILE_CONTRACT_SHA256,
                      profile=op.OP_NODE, root=str(self.dest),
                      executable=str(cli), executable_sha256=op.sha(cli),
                      node=str(node), node_sha256=op.sha(node), version='0.45.0',
                      installed_tree_sha256=identity)
        dependency.write_text('changed')
        with patch.object(activation.subprocess, 'check_output') as run:
            with self.assertRaisesRegex(ValueError, 'árbol instalado incorrecta'):
                activation.exports({'activation': {'brs': record}})
            run.assert_not_called()

    def test_restore_rejects_existing_destination(self):
        self.dest.mkdir()
        with self.assertRaisesRegex(ValueError, 'destino'):
            op.restore_node('brs', self.root, [], self.dest, {}, op.OP_NODE)


if __name__ == '__main__':
    unittest.main()

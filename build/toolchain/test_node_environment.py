"""Comprueba el aislamiento antes de ejecutar consumidores Node."""
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import native_activation as activation
import offline_provision as op


class NodeEnvironmentTests(unittest.TestCase):
    def test_version_probe_strips_node_and_npm_settings(self):
        with patch.dict(os.environ, {'NODE_OPTIONS': '--require external',
                                    'NODE_PATH': '/external',
                                    'NPM_CONFIG_USERCONFIG': '/external'}):
            with patch.object(op, 'run', return_value='10.9.2\n') as run:
                op.require_version(['npm', '--version'], '10.9.2')
        env = run.call_args.kwargs.get('env')
        self.assertIsNotNone(env, 'La sonda no puede heredar todo el entorno')
        self.assertNotIn('NODE_OPTIONS', env)
        self.assertNotIn('NODE_PATH', env)
        self.assertNotIn('NPM_CONFIG_USERCONFIG', env)

    def test_node_activation_rejects_inherited_options_before_execution(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            cli = root / 'node_modules/.bin/brs'
            cli.parent.mkdir(parents=True)
            cli.write_bytes(b'fixture')
            node = root / 'node'
            node.write_bytes(b'node fixture')
            for path in (cli, node):
                path.chmod(0o700)
            for name in ('package.json', 'package-lock.json'):
                (root / name).write_text('{}')
            record = {
                'disposition': 'qualified_for_activation',
                'qualification_evidence_sha256': 'a' * 64,
                'profile_contract_sha256': op.PROFILE_CONTRACT_SHA256,
                'profile': op.OP_NODE,
                'root': str(root),
                'executable': str(cli),
                'executable_sha256': op.sha(cli),
                'node': str(node),
                'node_sha256': op.sha(node),
                'version': '0.45.0',
                'installed_tree_sha256': op.node_tree_identity(root)['sha256'],
            }
            for key in ('NODE_OPTIONS', 'NODE_PATH'):
                with self.subTest(key=key), patch.dict(os.environ, {key: 'external'}):
                    with patch.object(activation.subprocess, 'check_output',
                                      side_effect=['v22.16.0', '0.45.0']) as run:
                        with self.assertRaisesRegex(ValueError, 'Entorno Node'):
                            activation.exports({'activation': {'brs': record}})
                        run.assert_not_called()

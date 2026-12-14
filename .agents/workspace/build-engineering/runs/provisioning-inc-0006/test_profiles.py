"""Contratos dirigidos AP04/AP05 y activación explícita."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch
import offline_provision as op

ROOT = Path(os.environ['XPR_TEST_ROOT'])
OP = 'XPR-OP-NODE22-NPM10-0001'


class ProfilesTests(unittest.TestCase):
    def approval(self, profile=OP):
        return {'hosts': {'brs': {'profile_id': profile,
            'profile_contract_sha256': op.PROFILE_CONTRACT_SHA256}}}

    def test_operational_positive(self):
        with patch.object(op, 'require_version') as require:
            op.admit_profile('brs', self.approval(), OP)
        self.assertEqual([c.args[1] for c in require.call_args_list],
                         ['v22.16.0', '10.9.2'])

    def test_historical_default(self):
        with patch.object(op, 'require_version') as require:
            op.admit_profile('brs', {}, 'historical')
        self.assertEqual([c.args[1] for c in require.call_args_list],
                         ['v24.22.3', '11.19.1'])

    def test_unapproved_profile(self):
        with self.assertRaises(ValueError):
            op.admit_profile('brs', {}, OP)

    def test_wrong_scope(self):
        with self.assertRaises(ValueError):
            op.admit_profile('dotnet_and_net48', self.approval(), OP)

    def test_wrong_contract(self):
        approval = self.approval()
        approval['hosts']['brs']['profile_contract_sha256'] = '0'*64
        with self.assertRaises(ValueError):
            op.admit_profile('brs', approval, OP)

    def test_wrong_runtime(self):
        with patch.object(op, 'require_version', side_effect=ValueError('wrong')):
            with self.assertRaisesRegex(ValueError, 'wrong'):
                op.admit_profile('brs', self.approval(), OP)

    def test_install_calls_admission_before_destination(self):
        with patch.object(op, 'check_host_approval'), patch.object(
                op, 'admit_profile', side_effect=ValueError('profile')):
            with tempfile.TemporaryDirectory() as tmp:
                dest = Path(tmp)/'new'
                with self.assertRaisesRegex(ValueError, 'profile'):
                    op.provision('brs', None, {}, dest, profile=OP)
                self.assertFalse(dest.exists())

    def test_node_options(self):
        self.assertTrue({'--engine-strict', '--ignore-scripts', '--offline',
                         '--no-audit', '--no-fund'} <= set(op.node_options('/tmp/c')))

    def test_auxiliary_wheel_independent(self):
        plan = {'entries': [{'package': 'packaging', 'file': 'wheels/p.whl'}]}
        row = op.auxiliary_wheel(plan, 'python_analysis')
        self.assertEqual(row['package'], 'packaging')
        self.assertIsNone(op.auxiliary_wheel(plan, 'brs'))

    def test_no_implicit_activation(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            env = dict(os.environ, XPR_TOOLS=str(root), HOME=str(root))
            for key in ('DOTNET_ROOT', 'XPR_ACTIVATION', 'XPR_ACTIVATION_SHA256'):
                env.pop(key, None)
            p = subprocess.run(['bash', '-c', 'source build/env.sh; printf "%s" "${DOTNET_ROOT:-}"'], cwd=ROOT, env=env, text=True, capture_output=True)
            self.assertEqual(p.returncode, 0, p.stderr)
            self.assertEqual(p.stdout, '')

    def test_invalid_activation_fails(self):
        with tempfile.TemporaryDirectory() as tmp:
            record = Path(tmp)/'approval.json'
            record.write_text('{}')
            env = dict(os.environ, XPR_ACTIVATION=str(record), XPR_ACTIVATION_SHA256='0'*64)
            p = subprocess.run(['bash', '-c', 'source build/env.sh'], cwd=ROOT, env=env, capture_output=True)
            self.assertNotEqual(p.returncode, 0)

    def test_legacy_requires_explicit_selection(self):
        for path in ('build/provision.sh','research/bootstrap.sh'):
            p = subprocess.run(['bash', path], cwd=ROOT, capture_output=True)
            self.assertEqual(p.returncode, 2)


if __name__ == '__main__':
    unittest.main()

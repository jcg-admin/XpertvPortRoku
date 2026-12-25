"""Contratos de migración sin descargar ni ejecutar runtimes del producto."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch
import native_activation as target

ROOT = Path(__file__).resolve().parents[2]


class Legacy(unittest.TestCase):
    def setUp(self):
        # Cada fixture parte de una sesión Node sin opciones externas.
        clean = dict(os.environ)
        clean.pop("NODE_OPTIONS", None)
        clean.pop("NODE_PATH", None)
        environment = patch.dict(os.environ, clean, clear=True)
        environment.start()
        self.addCleanup(environment.stop)

    def run_shell(self, *args, **env):
        return subprocess.run(['bash', *args], cwd=ROOT,
                              env={**os.environ, **env}, capture_output=True, text=True)

    def test_legacy_provision_guidance(self):
        for command in ('build/provision.sh', '.agents/tools/bootstrap.sh'):
            result = self.run_shell(command)
            self.assertEqual(result.returncode, 2)
            self.assertIn('sin argumentos no instala', result.stderr)

    def test_node_legacy_guidance(self):
        result = self.run_shell('build/node-tools.sh', '/tmp/not-created')
        self.assertEqual(result.returncode, 2)
        self.assertIn('DESTINO legacy', result.stderr)

    def test_env_inert_defaults(self):
        with tempfile.TemporaryDirectory() as tmp:
            result = self.run_shell('-c', 'source build/env.sh; printf "%s|%s" "$DOTNET_CLI_HOME" "$UV_CACHE_DIR"', XPR_TOOLS=tmp, XPR_CACHE=tmp+'/cache', XPR_ACTIVATION='', XPR_ACTIVATION_SHA256='', DOTNET_CLI_HOME='', UV_CACHE_DIR='')
            self.assertEqual(result.stdout, tmp+'/home|'+tmp+'/cache/uv')

    def test_no_prepare_activation(self):
        text = (ROOT/'build/recover.sh').read_text()
        self.assertIn('if [[ $mode == build ]]; then\n', text)
        self.assertIn('"$XPR_PYTHON_ANALYSIS" -B build/candidates.py', text)

    def test_recovery_build_requires_activation(self):
        rev = '9b99313eb59e4a379f64b201be2e922e60f0bf67'
        result = self.run_shell('build/recover.sh', rev, 'optimized', 'build', XPR_ACTIVATION='', XPR_ACTIVATION_SHA256='')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('adjudicación explícita', result.stderr)

    def test_node_path_substitution(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            node = root/'other-node'; node.write_bytes(b'node')
            cli = root/'node_modules/.bin/brs'; cli.parent.mkdir(parents=True); cli.write_bytes(b'cli')
            record = dict(disposition='qualified_for_activation',
                qualification_evidence_sha256='a'*64, profile_contract_sha256=target.PROFILE_CONTRACT_SHA256,
                profile=target.OP_NODE, executable=str(cli), executable_sha256=target.sha(cli),
                root=str(root), node=str(node), node_sha256=target.sha(node), version='0.45.0')
            with patch.object(target.subprocess,'check_output',side_effect=['v22.16.0\n','0.45.0\n']):
                with self.assertRaisesRegex(ValueError,'resolución PATH'):
                    target.exports({'activation':{'brs':record}})

    def test_real_path_activation_and_stale_variables(self):
        import json
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            node = root/'node'; node.write_text('#!/bin/sh\nprintf "v22.16.0\\n"\n'); node.chmod(0o700)
            cli = root/'node_modules/.bin/brs'; cli.parent.mkdir(parents=True)
            cli.write_text('#!/bin/sh\nprintf "brs 0.45.0\\n"\n'); cli.chmod(0o700)
            record = dict(disposition='qualified_for_activation',
                qualification_evidence_sha256='a'*64, profile_contract_sha256=target.PROFILE_CONTRACT_SHA256,
                profile=target.OP_NODE, executable=str(cli), executable_sha256=target.sha(cli),
                root=str(root), node=str(node), node_sha256=target.sha(node), version='0.45.0')
            (root/'package.json').write_text('{}')
            (root/'package-lock.json').write_text('{}')
            record['installed_tree_sha256'] = target.node_tree_identity(root)['sha256']
            approval = root/'approval.json'
            approval.write_text(json.dumps({'activation':{'brs':record}}))
            result = self.run_shell('-c', 'source build/env.sh && printf "%s|%s|%s" "$(command -v node)" "$BRS" "${BSC-unset}"',
                XPR_ACTIVATION=str(approval), XPR_ACTIVATION_SHA256=target.sha(approval), BSC='/wrong/bsc')
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(result.stdout, f'{node}|{cli}|unset')

    def test_selected_python_group(self):
        import json
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp); executable=root/'venv/bin/python'
            executable.parent.mkdir(parents=True)
            executable.write_text('#!/bin/sh\nprintf "Python 3.12.14\\n"\n'); executable.chmod(0o700)
            executable.with_name('python3').symlink_to(executable)
            record=dict(disposition='qualified_for_activation', qualification_evidence_sha256='a'*64,
                profile_contract_sha256=target.PROFILE_CONTRACT_SHA256,profile='historical',
                executable=str(executable),executable_sha256=target.sha(executable),root=str(root),version='Python 3.12.14')
            approval=root/'approval.json'; approval.write_text(json.dumps({'activation':{'python_analysis':record}}))
            env=dict(XPR_ACTIVATION=str(approval),XPR_ACTIVATION_SHA256=target.sha(approval),XPR_PYTHON_GROUP='analysis')
            result=self.run_shell('-c','source build/env.sh && printf "%s|%s" "$(command -v python3)" "$UV_PROJECT_ENVIRONMENT"',**env)
            self.assertEqual(result.returncode,0,result.stderr)
            self.assertEqual(result.stdout,f'{executable.with_name("python3")}|{root/"venv"}')
            env['XPR_PYTHON_GROUP']='docs'
            result=self.run_shell('-c','source build/env.sh',**env)
            self.assertNotEqual(result.returncode,0)
            self.assertIn('Grupo Python no adjudicado',result.stderr)

if __name__ == '__main__': unittest.main()

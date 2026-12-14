"""Caracterización diferencial de nuevas fronteras; dobles sin instalación."""
import copy
import itertools
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

from controls import (PERMISSIONS, digest, proposed_gate, validate_membership,
                      verify_render)

ROOT = Path(os.environ['XPR_TEST_INTEGRATED']).resolve()
MODE = os.environ['XPR_TEST_MODE']
sys.path.insert(0, str(ROOT / 'build/toolchain'))
import acquire_x02 as ac
import offline_provision as op
import native_activation as na


class Cases(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.base = Path(tmp.name)

    def test_permission_truth_table(self):
        # Oráculos independientes: índices explícitos por operación.
        required = ((0,), (0, 1), (0, 2), (0, 2, 3), (0, 2, 4))
        scope = dict(lot='brs', profile='fixture', dest='/fixture/new',
                     receipt_sha256='1'*64, lock_sha256='2'*64,
                     tree_sha256='3'*64)
        for bits in itertools.product((False, True), repeat=5):
            doc = {'bindings': scope, 'decisions': dict(zip(PERMISSIONS,
                   ['approved' if x else 'pending' for x in bits]))}
            for operation, indices in zip(PERMISSIONS, required):
                with self.subTest(bits=bits, operation=operation):
                    if all(bits[i] for i in indices):
                        self.assertTrue(proposed_gate(doc, operation, scope))
                    else:
                        with self.assertRaises(ValueError):
                            proposed_gate(doc, operation, scope)

    def test_gate_rejects_wrong_types_and_conflicting_fields(self):
        scope = dict(lot='brs', profile='fixture', dest='/fixture/new',
                     receipt_sha256='1'*64, lock_sha256='2'*64,
                     tree_sha256='3'*64)
        doc = {'bindings': scope, 'decisions': dict.fromkeys(PERMISSIONS, 'approved')}
        for value in (True, 1, None, [], {}, 'unknown'):
            altered = copy.deepcopy(doc)
            altered['decisions']['redistribution'] = value
            with self.subTest(value=value), self.assertRaises(ValueError):
                proposed_gate(altered, 'normal_installation', scope)
        altered = copy.deepcopy(doc)
        altered['requested_decisions'] = dict(altered['decisions'], host='denied')
        with self.assertRaisesRegex(ValueError, 'contradictorios'):
            proposed_gate(altered, 'normal_installation', scope)
        for key in scope:
            altered = copy.deepcopy(doc)
            altered['bindings'][key] = '0'*64 if key.endswith('_sha256') else 'other'
            with self.subTest(key=key), self.assertRaises(ValueError):
                proposed_gate(altered, 'normal_installation', scope)

    def test_nested_duplicate_distinguishes_prior_candidate(self):
        raw = b'{"hosts":{"brs":{"profile_id":"a","profile_id":"b"}}}'
        path = self.base / 'authority.json'
        path.write_bytes(raw)
        if MODE == 'original':
            self.assertEqual(op.load_approval(path, digest(raw))['hosts']['brs']['profile_id'], 'b')
        else:
            with self.assertRaises(ValueError):
                op.load_approval(path, digest(raw))

    def test_entry_composition_independent_denials_and_ignored_bindings(self):
        payload = self.base / 'payload'
        payload.mkdir()
        (payload / 'original').write_bytes(b'fixture')
        plan = {'required_unique': 1, 'entries': [{'file': 'original',
                'hashes': {'sha256': digest(b'fixture')}}],
                'lots': {'brs': {'files': ['original']}}}
        planpath = self.base / 'plan.json'
        planpath.write_text(json.dumps(plan))
        snap = {'platform': 'linux-x86_64', 'os_id': 'debian', 'os_version': '13',
                'libc': ['glibc', '2.41'], 'tools': {'node': {'path': '/fixture/node', 'sha256': 'a'*64},
                'npm': {'path': '/fixture/npm', 'sha256': 'b'*64}}}
        dest = self.base / 'new'
        scope = dict(lot='brs', profile=op.OP_NODE, dest=str(dest),
                     receipt_sha256='1'*64, lock_sha256='2'*64, tree_sha256='3'*64)
        doc = {'plan_sha256': op.sha(planpath), 'bindings': scope,
               'decisions': dict.fromkeys(PERMISSIONS, 'approved'),
               'entries': {'original': {'sha256': digest(b'fixture'), 'disposition': 'approved_for_internal_use',
               'license': 'fixture', 'notice_reference': 'fixture'}},
               'hosts': {'brs': {'disposition': 'approved_for_installation', 'abi_evidence_sha256': 'c'*64,
               'provenance_evidence_sha256': 'd'*64, 'snapshot': snap, 'profile_id': op.OP_NODE,
               'profile_contract_sha256': op.PROFILE_CONTRACT_SHA256}}}
        authority = self.base / 'authority.json'
        variants = [('entry_denied', ('entries','original','disposition'), 'pending', False),
                    ('host_denied', ('hosts','brs','disposition'), 'pending', False),
                    ('profile_swap', ('hosts','brs','profile_id'), 'other', False)]
        variants += [(key, ('bindings', key), 'other', True) for key in scope]
        for name, keys, value, reaches_restore in variants:
            with self.subTest(name=name):
                mutated = copy.deepcopy(doc)
                cur = mutated
                for key in keys[:-1]:
                    cur = cur[key]
                cur[keys[-1]] = value
                authority.write_text(json.dumps(mutated))
                argv = ['offline_provision.py', 'brs', str(payload), str(authority), str(dest),
                        '--approval-sha256', op.sha(authority), '--profile', op.OP_NODE]
                with patch.object(op, 'PLAN', planpath), patch.object(op, 'observe_host', return_value=snap), \
                        patch.object(op, 'require_version'), patch.object(op.platform, 'libc_ver', return_value=('glibc','2.41')), \
                        patch.object(op, 'restore_node') as restore, patch.object(sys, 'argv', argv):
                    if reaches_restore:
                        with self.assertRaises(FileNotFoundError):
                            op.main()
                        restore.assert_called_once()
                        with self.assertRaises(ValueError):
                            proposed_gate(mutated, 'normal_installation', scope)
                    else:
                        with self.assertRaises(ValueError):
                            op.main()
                        restore.assert_not_called()
                self.assertFalse(dest.exists())
                self.assertEqual((payload/'original').read_bytes(), b'fixture')

    def test_lot_membership_and_count_mismatches(self):
        plan = {'required_unique': 1, 'entries': [{'file':'a', 'lots':['other']}],
                'lots': {'fixture': {'files':['a'], 'count':2}}}
        self.assertEqual(ac.selected(plan, ['fixture']), plan['entries'])
        with self.assertRaises(ValueError):
            validate_membership(plan)
        plan['lots']['fixture']['count'] = 1
        with self.assertRaises(ValueError):
            validate_membership(plan)
        plan['entries'][0]['lots'] = ['fixture']
        self.assertTrue(validate_membership(plan))

    def test_receiver_bytes_not_archive_qualification(self):
        raw = b'not a zip archive'
        (self.base/'fixture.whl').write_bytes(raw)
        plan = {'required_unique':1,'entries':[{'file':'fixture.whl','hashes':{'sha256':digest(raw)}}],
                'lots':{'fixture':{'files':['fixture.whl']}}}
        planpath = self.base/'plan.json'
        planpath.write_text(json.dumps(plan))
        for invalid in (False, True):
            report = self.base / ('bad.json' if invalid else 'good.json')
            if invalid:
                (self.base/'fixture.whl').write_bytes(b'changed')
            with patch.object(sys,'argv',['acquire_x02.py',str(planpath),str(self.base),'verify','fixture','--report',str(report)]):
                self.assertEqual(ac.main(), 2 if invalid else 0)
            result = json.loads(report.read_text())
            self.assertEqual(result['verified'], 0 if invalid else 1)
            self.assertEqual(result['entries'][0]['status'], 'failed' if invalid else 'verified_bytes_only')
            self.assertEqual(result['installation'], 'not_executed')

    def activation_fixture(self):
        root = self.base/'dest'
        cli = root/'node_modules/.bin/brs'
        cli.parent.mkdir(parents=True)
        cli.write_bytes(b'ORIGINAL'); cli.chmod(0o700)
        node = self.base/'node'; node.write_bytes(b'NODE'); node.chmod(0o700)
        for name in ('package.json','package-lock.json'):
            (root/name).write_text('{}')
        record = {'disposition':'qualified_for_activation','qualification_evidence_sha256':'a'*64,
                  'profile_contract_sha256':op.PROFILE_CONTRACT_SHA256,'profile':op.OP_NODE,
                  'root':str(root),'executable':str(cli),'executable_sha256':digest(b'ORIGINAL'),
                  'node':str(node),'node_sha256':digest(b'NODE'),'installed_tree_sha256':op.node_tree_identity(root)['sha256'],'version':'0.45.0'}
        return root, node, cli, {'activation':{'brs':record}}

    def test_late_swap_after_probe_checks_not_prevented(self):
        root, node, cli, doc = self.activation_fixture()
        seen = []
        real_which = na.shutil.which
        def probe(args, **kwargs):
            seen.append(Path(args[0]).read_bytes())
            return 'v22.16.0' if Path(args[0]) == node else '0.45.0'
        def late(name, **kwargs):
            if name == 'brs':
                cli.write_bytes(b'CHANGED')
            return real_which(name, **kwargs)
        with patch.dict(os.environ, {'NODE_OPTIONS':'','NODE_PATH':'','XPR_PYTHON_GROUP':''}), \
                patch.object(na.subprocess,'check_output',side_effect=probe), \
                patch.object(na.shutil,'which',side_effect=late):
            result = na.exports(doc)
        self.assertIn('export BRS=',result)
        self.assertEqual(seen,[b'NODE',b'ORIGINAL'])
        self.assertEqual(cli.read_bytes(),b'CHANGED')

    def test_probe_effect_persists_after_detection(self):
        root, node, cli, doc = self.activation_fixture()
        seen = []
        def probe(args, **kwargs):
            if Path(args[0]) == node:
                return 'v22.16.0'
            seen.append('synthetic side effect')
            (root/'package-lock.json').write_text('{"changed":true}')
            return '0.45.0'
        with patch.dict(os.environ, {'NODE_OPTIONS':'','NODE_PATH':'','XPR_PYTHON_GROUP':''}), \
                patch.object(na.subprocess,'check_output',side_effect=probe):
            if MODE == 'original':
                self.assertIn('export BRS=',na.exports(doc))
            else:
                with self.assertRaises(ValueError):
                    na.exports(doc)
        self.assertEqual(seen,['synthetic side effect'])
        self.assertEqual((root/'package-lock.json').read_text(),'{"changed":true}')

    def test_render_receipt_synthetic_negative_controls(self):
        source = b'@startuml\n@enduml\n'
        svg = b'<svg xmlns="http://www.w3.org/2000/svg"/>'
        record = {'source_sha256':digest(source),'svg_sha256':digest(svg)}
        self.assertTrue(verify_render(source,[svg,svg],record))
        for src, outputs in [(source+b' ',[svg,svg]),(source,[svg,None]),
                             (source,[svg,b'<svg/>']), (source,[None,None])]:
            with self.subTest(outputs=outputs), self.assertRaises(ValueError):
                verify_render(src,outputs,record)
        invalid = b'<html/>'
        with self.assertRaises(ValueError):
            verify_render(source,[invalid,invalid],dict(record,svg_sha256=digest(invalid)))


if __name__ == '__main__':
    unittest.main(verbosity=2)

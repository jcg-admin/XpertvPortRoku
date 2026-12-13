"""Oráculos RED/GREEN del candidato, con datos no operativos."""
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
from qualification import digest

ROOT = Path(os.environ['XPR_TEST_INTEGRATED']).resolve()
sys.path.insert(0, str(ROOT/'build/toolchain'))
import acquire_x02 as ac
import offline_provision as op
import native_activation as na


class Contract(unittest.TestCase):
    def setUp(self):
        tmp=tempfile.TemporaryDirectory(); self.addCleanup(tmp.cleanup)
        self.base=Path(tmp.name)

    def test_reject_ambiguous_document(self):
        p=self.base/'authority.json'; raw=b'{"scope":"one","scope":"two"}'; p.write_bytes(raw)
        with self.assertRaises(ValueError): op.load_approval(p,digest(raw))

    def test_reject_nonobject_document(self):
        p=self.base/'authority.json'; raw=b'[]'; p.write_bytes(raw)
        with self.assertRaises(ValueError): op.load_approval(p,digest(raw))

    def test_reject_duplicate_inventory_rows(self):
        row={'file':'a'}
        plan={'required_unique':1,'entries':[row,row],'lots':{'fixture':{'files':['a']}}}
        with self.assertRaises(ValueError): ac.selected(plan,['fixture'])

    def test_reject_duplicate_lot_membership(self):
        plan={'required_unique':1,'entries':[{'file':'a'}],'lots':{'fixture':{'files':['a','a']}}}
        with self.assertRaises(ValueError): ac.selected(plan,['fixture'])

    def test_reject_swap_before_cli_probe(self):
        root=self.base/'dest'; cli=root/'node_modules/.bin/brs'; cli.parent.mkdir(parents=True)
        cli.write_bytes(b'ORIGINAL'); cli.chmod(0o700)
        node=self.base/'node'; node.write_bytes(b'NODE'); node.chmod(0o700)
        for name in ('package.json','package-lock.json'): (root/name).write_text('{}')
        record={'disposition':'qualified_for_activation','qualification_evidence_sha256':'a'*64,
                'profile_contract_sha256':op.PROFILE_CONTRACT_SHA256,'profile':op.OP_NODE,
                'root':str(root),'executable':str(cli),'executable_sha256':digest(b'ORIGINAL'),
                'node':str(node),'node_sha256':digest(b'NODE'),'installed_tree_sha256':op.node_tree_identity(root)['sha256'],'version':'0.45.0'}
        observed=[]
        def probe(args,**kwargs):
            if Path(args[0])==node:
                tmp=cli.with_name('new'); tmp.write_bytes(b'CHANGED'); tmp.chmod(0o700); tmp.replace(cli)
                return 'v22.16.0'
            observed.append(cli.read_bytes()); return '0.45.0'
        with patch.dict(os.environ,{'NODE_OPTIONS':'','NODE_PATH':''}), patch.object(na.subprocess,'check_output',side_effect=probe):
            with self.assertRaises(ValueError): na.exports({'activation':{'brs':record}})
        self.assertEqual(observed,[])

    def test_reject_mutation_during_cli_probe_before_export(self):
        root=self.base/'dest'; cli=root/'node_modules/.bin/brs'; cli.parent.mkdir(parents=True)
        cli.write_bytes(b'ORIGINAL'); cli.chmod(0o700)
        node=self.base/'node'; node.write_bytes(b'NODE'); node.chmod(0o700)
        for name in ('package.json','package-lock.json'): (root/name).write_text('{}')
        record={'disposition':'qualified_for_activation','qualification_evidence_sha256':'a'*64,
                'profile_contract_sha256':op.PROFILE_CONTRACT_SHA256,'profile':op.OP_NODE,
                'root':str(root),'executable':str(cli),'executable_sha256':digest(b'ORIGINAL'),
                'node':str(node),'node_sha256':digest(b'NODE'),'installed_tree_sha256':op.node_tree_identity(root)['sha256'],'version':'0.45.0'}
        def probe(args,**kwargs):
            if Path(args[0])==node: return 'v22.16.0'
            (root/'package-lock.json').write_text('{"changed":true}')
            return '0.45.0'
        with patch.dict(os.environ,{'NODE_OPTIONS':'','NODE_PATH':''}), patch.object(na.subprocess,'check_output',side_effect=probe):
            with self.assertRaises(ValueError): na.exports({'activation':{'brs':record}})

    def test_validated_stage_before_consumer_still_independent(self):
        # Control nominal para evitar un arreglo que rechace todo.
        p=self.base/'authority.json'; raw=b'{"scope":"fixture"}'; p.write_bytes(raw)
        self.assertEqual(op.load_approval(p,digest(raw)),{'scope':'fixture'})
        self.assertEqual(ac.selected({'required_unique':1,'entries':[{'file':'a'}], 'lots':{'fixture':{'files':['a']}}},['fixture']),[{'file':'a'}])

if __name__=='__main__': unittest.main(verbosity=2)

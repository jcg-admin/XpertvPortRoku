"""Contrato candidato para consistencia; no adjudicación productiva."""
import copy
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

from controls import digest, PERMISSIONS, proposed_gate

ROOT = Path(os.environ['XPR_TEST_INTEGRATED']).resolve()
sys.path.insert(0, str(ROOT/'build/toolchain'))
import acquire_x02 as ac


class ReceiverContract(unittest.TestCase):
    def test_reject_count(self):
        plan = self.plan()
        plan['lots']['fixture']['count'] = 2
        with self.assertRaises(ValueError):
            ac.selected(plan, ['fixture'])

    def test_reject_inverse_membership(self):
        plan = self.plan()
        plan['entries'][0]['lots'] = ['other']
        with self.assertRaises(ValueError):
            ac.selected(plan, ['fixture'])

    def test_reject_duplicate_reverse_membership(self):
        plan = self.plan()
        plan['entries'][0]['lots'] = ['fixture','fixture']
        with self.assertRaises(ValueError):
            ac.selected(plan, ['fixture'])

    def test_no_positive_receipt_for_inconsistent_count(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root/'a').write_bytes(b'fixture')
            plan = self.plan()
            plan['lots']['fixture']['count'] = 2
            path = root/'plan.json'; path.write_text(json.dumps(plan))
            report = root/'report.json'
            with patch.object(sys,'argv',['acquire_x02.py',str(path),str(root),'verify','fixture','--report',str(report)]):
                with self.assertRaises(ValueError):
                    ac.main()
            self.assertFalse(report.exists())
            self.assertEqual((root/'a').read_bytes(),b'fixture')

    def test_nominal_fixture_and_real_inventory(self):
        plan = self.plan()
        self.assertEqual(ac.selected(plan,['fixture']),plan['entries'])
        historical = json.loads((ROOT/'build/toolchain/x02-lots.json').read_bytes())
        self.assertEqual(len(ac.selected(historical,['all'])),287)
        for lot, group in historical['lots'].items():
            self.assertEqual(len(ac.selected(historical,[lot])),group['count'])

    @staticmethod
    def plan():
        return {'required_unique':1,'entries':[{'file':'a','lots':['fixture'],
                'hashes':{'sha256':digest(b'fixture')}}],
                'lots':{'fixture':{'files':['a'],'count':1}}}


class CompositionContract(unittest.TestCase):
    def test_proposed_gate_before_double(self):
        scope = dict(lot='brs',profile='fixture',dest='/fixture/new',
                     receipt_sha256='1'*64,lock_sha256='2'*64,tree_sha256='3'*64)
        doc = {'decisions':dict.fromkeys(PERMISSIONS,'approved'),'bindings':scope}
        # Adaptador experimental, no ruta productiva ni autoridad otorgada.
        def entry(candidate, operation, consumer):
            proposed_gate(candidate,operation,scope)
            consumer()
        for operation, required in [('normal_installation',('internal_use','host','normal_installation')),
                                    ('activation',('internal_use','host','activation')),
                                    ('redistribution',('internal_use','redistribution'))]:
            for key in required:
                candidate = copy.deepcopy(doc)
                candidate['decisions'][key] = 'denied'
                effects = []
                with self.subTest(operation=operation,key=key), self.assertRaises(ValueError):
                    entry(candidate,operation,lambda:effects.append('called'))
                self.assertEqual(effects,[])
            effects = []
            entry(doc,operation,lambda:effects.append('called'))
            self.assertEqual(effects,['called'])


if __name__ == '__main__':
    unittest.main(verbosity=2)

"""Candidato de vinculación explícita de operación, sin autoridad real."""
import copy
import sys
from pathlib import Path
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'inc-0014'))
from controls import proposed_gate, PERMISSIONS, REQUIRED


def scoped_gate(document, operation, observed):
    if document.get('operation') != operation:
        raise ValueError('Operación no vinculada')
    return proposed_gate(document, operation, observed)


class ScopeContract(unittest.TestCase):
    def setUp(self):
        self.scope = dict(lot='fixture', profile='fixture', dest='/private',
                          receipt_sha256='1'*64, lock_sha256='2'*64,
                          tree_sha256='3'*64)
        self.doc = dict(decisions=dict.fromkeys(PERMISSIONS, 'approved'),
                        bindings=self.scope, operation='internal_use')

    def test_cross_operation_replay(self):
        for operation in REQUIRED:
            if operation != 'internal_use':
                with self.subTest(operation=operation):
                    self.assertTrue(proposed_gate(self.doc, operation, self.scope))
                    with self.assertRaisesRegex(ValueError, 'Operación'):
                        scoped_gate(self.doc, operation, self.scope)

    def test_exact_operation(self):
        self.assertTrue(scoped_gate(self.doc, 'internal_use', self.scope))

    def test_pending_remains_rejected(self):
        doc = copy.deepcopy(self.doc)
        doc['decisions']['internal_use'] = 'pending'
        with self.assertRaisesRegex(ValueError, 'Permiso'):
            scoped_gate(doc, 'internal_use', self.scope)

    def test_changed_destination_remains_rejected(self):
        with self.assertRaisesRegex(ValueError, 'Vinculación'):
            scoped_gate(self.doc, 'internal_use', dict(self.scope, dest='/other'))


if __name__ == '__main__':
    unittest.main(verbosity=2)

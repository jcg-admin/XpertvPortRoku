"""Pruebas de cobertura y rechazo de autoridad no respaldada."""
import copy
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / '.agents/tools'))
import execution_register as control


class ExecutionRegisterTests(unittest.TestCase):
    """Comprueba el registro efectivo sin alterar originales."""

    def setUp(self):
        """Carga una copia independiente del registro candidato."""
        self.register = control.load(ROOT, control.REGISTER)

    def test_actual_population(self):
        """Comprueba todas las relaciones y evidencias actuales."""
        result = control.validate(ROOT, self.register)
        state_count = len(list((ROOT / '.agents/workspace').glob(
            '*/runs/w*-as-is-*/*/execution-state.json')))
        self.assertEqual(result['tasks'], len(self.register['tasks']))
        received_count = sum(result['status_counts'].get(status, 0)
                             for status in ('awaiting_review', 'replanning'))
        self.assertEqual(received_count, state_count)
        self.assertFalse(result['acceptance_granted'])

    def test_partial_state_cannot_be_reported_as_completed(self):
        """Impide convertir una recepción parcial en revisión final."""
        partial = next((row for row in self.register['tasks']
                        if row['observed_status'] == 'replanning'), None)
        if partial is None:
            self.skipTest('No partial receipt in this reference')
        partial['observed_status'] = 'awaiting_review'
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.register)

    def test_duplicate_task_rejected(self):
        """No admite dos registros de la misma tarea."""
        self.register['tasks'].append(copy.deepcopy(self.register['tasks'][0]))
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.register)

    def test_missing_task_rejected(self):
        """Una tarea contractual no puede desaparecer."""
        self.register['tasks'].pop()
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.register)

    def test_authority_claim_rejected(self):
        """Una proyección no puede autoautorizarse."""
        self.register['authority_granted'] = True
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.register)

    def test_acceptance_claim_rejected(self):
        """Un estado de recepción no concede aceptación."""
        self.register['tasks'][0]['acceptance_granted'] = True
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.register)

    def test_wrong_owner_rejected(self):
        """Rechaza una transferencia de Ownership implícita."""
        self.register['tasks'][0]['agent_id'] = 'XPR-WORKER-03'
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.register)

    def test_changed_contract_rejected(self):
        """Comprueba la identidad exacta del contrato."""
        dispatch = next(iter(self.register['dispatches'].values()))
        dispatch['contract_sha256'] = 'invalid'
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.register)

    def test_changed_evidence_rejected(self):
        """Comprueba la identidad de una evidencia referenciada."""
        received = next(row for row in self.register['tasks']
                        if row['state_evidence'])
        received['state_evidence']['evidence'][0]['sha256'] = 'invalid'
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.register)

    def test_received_state_cannot_disappear(self):
        """Impide convertir evidencia recibida en despacho sin recepción."""
        received = next(row for row in self.register['tasks']
                        if row['state_evidence'])
        received['state_evidence'] = None
        received['observed_status'] = 'dispatched_not_received'
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.register)

    def test_cycle_rejected(self):
        """Rechaza una dependencia circular aunque no esté ejecutándose."""
        rows = {'a': {'dependencies': ['b'], 'prior_evidence_tasks': []},
                'b': {'dependencies': ['a'], 'prior_evidence_tasks': []}}
        with self.assertRaises(ValueError):
            control.validate_dependencies(rows)

    def test_unknown_dependency_rejected(self):
        """No permite dependencias sin identidad registrada."""
        rows = {'a': {'dependencies': ['missing'],
                      'prior_evidence_tasks': []}}
        with self.assertRaises(ValueError):
            control.validate_dependencies(rows)


if __name__ == '__main__':
    unittest.main()

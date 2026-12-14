"""Contratos de identidad y no concesión de autoridad."""
from pathlib import Path
import sys
import unittest

from jsonschema import ValidationError

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / '.agents/tools'))
import execution_state as control


class ExecutionStateTests(unittest.TestCase):
    def setUp(self):
        self.state = dict(execution_id='XPR-TSK-ASIS-R02-01',
                          pbi_id='XPR-PBI-ASIS-R02',
                          plan_revision='a' * 40, base_revision='b' * 40,
                          agent_id='XPR-WORKER-01', workflow_version='0.1.0',
                          state='awaiting_review', steps=[],
                          evidence_refs=[], blocker_refs=[])

    def test_as_is(self):
        result = control.validate(ROOT, self.state)
        self.assertEqual(result['state'], 'awaiting_review')
        self.assertFalse(result['authority_verified'])
        self.assertFalse(result['acceptance_granted'])

    def test_infrastructure(self):
        self.state['pbi_id'] = 'XPR-PLN-PBI-0001'
        self.state['execution_id'] = 'synthetic-infra-execution'
        self.assertEqual(control.validate(ROOT, self.state)['shape_and_reference'],
                         'PASS')

    def test_unknown_infrastructure(self):
        self.state['pbi_id'] = 'XPR-PLN-PBI-9999'
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.state)

    def test_invalid_namespace(self):
        self.state['pbi_id'] = 'XPR-PBI-ASIS-R99'
        with self.assertRaises(ValidationError):
            control.validate(ROOT, self.state)

    def test_mismatched_task(self):
        self.state['pbi_id'] = 'XPR-PBI-ASIS-R03'
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.state)

    def test_relink_to_infrastructure(self):
        self.state['pbi_id'] = 'XPR-PLN-PBI-0001'
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.state)

    def test_wrong_agent(self):
        self.state['agent_id'] = 'XPR-WORKER-02'
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.state)

    def test_unexpected_field(self):
        self.state['priority'] = 'P0'
        with self.assertRaises(ValidationError):
            control.validate(ROOT, self.state)

    def test_no_adjudication(self):
        self.state['state'] = 'accepted'
        self.assertFalse(control.validate(ROOT, self.state)['acceptance_granted'])

    def test_old_workflow_version_unchanged(self):
        self.state['workflow_version'] = '0.2.0'
        with self.assertRaises(ValidationError):
            control.validate(ROOT, self.state)

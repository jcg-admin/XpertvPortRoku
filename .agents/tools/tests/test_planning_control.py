"""Contratos sintéticos; no representan autorización real."""
import importlib.util
import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[3]
SPEC = importlib.util.spec_from_file_location(
    'planning_control', ROOT / '.agents/tools/planning_control.py')
control = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(control)


class PlanningTests(unittest.TestCase):
    def setUp(self):
        self.backlog = json.loads((ROOT / control.BACKLOG).read_text())
        self.workflow = json.loads((ROOT / control.WORKFLOW).read_text())

    def test_population(self):
        self.assertEqual(len(control.validate(self.backlog)), 13)

    def test_no_current_eligible(self):
        self.assertEqual(control.eligible(self.backlog), [])

    def test_duplicate_source(self):
        self.backlog['items'][1]['source_ids'].append('PLN-01')
        with self.assertRaises(ValueError):
            control.validate(self.backlog)

    def test_missing_source(self):
        self.backlog['items'][0]['source_ids'].pop()
        with self.assertRaises(ValueError):
            control.validate(self.backlog)

    def test_duplicate_id(self):
        self.backlog['items'][1]['id'] = self.backlog['items'][0]['id']
        with self.assertRaises(ValueError):
            control.validate(self.backlog)

    def test_unknown_dependency(self):
        self.backlog['items'][0]['dependencies'] = ['XPR-PLN-PBI-9999']
        with self.assertRaises(ValueError):
            control.validate(self.backlog)

    def test_duplicate_dependency(self):
        task = self.backlog['items'][2]
        task['dependencies'].append(task['dependencies'][0])
        with self.assertRaisesRegex(ValueError, 'Dependencia duplicada'):
            control.validate(self.backlog)

    def test_cycle(self):
        self.backlog['items'][0]['dependencies'] = [self.backlog['items'][2]['id']]
        with self.assertRaises(ValueError):
            control.validate(self.backlog)

    def test_declared_ready_is_not_authority(self):
        self.backlog['items'][0]['state'] = 'ready'
        self.assertEqual(control.eligible(self.backlog), [])

    def test_dependency_pending(self):
        self.backlog['items'][2].update(state='ready', authorization='authorized')
        self.assertEqual(control.eligible(self.backlog), [])

    def test_block_local(self):
        for item in self.backlog['items'][:2]:
            item.update(state='ready', authorization='authorized')
        self.backlog['items'][0]['blockers'] = ['synthetic']
        self.assertEqual(control.eligible(self.backlog), [self.backlog['items'][1]['id']])

    def test_dependency_accepted(self):
        for item in self.backlog['items'][:2]:
            item.update(state='accepted', authorization='authorized', evidence=['synthetic'])
        self.backlog['items'][2].update(state='ready', authorization='authorized')
        self.assertEqual(control.eligible(self.backlog), [self.backlog['items'][2]['id']])

    def test_accepted_requires_evidence(self):
        self.backlog['items'][0].update(state='accepted', authorization='authorized')
        with self.assertRaises(ValueError):
            control.validate(self.backlog)

    def test_transition_requires_declared_guards(self):
        self.assertFalse(control.permits(self.workflow, 'planned', 'executing', []))
        self.assertTrue(control.permits(self.workflow, 'planned', 'executing', self.workflow['guards']['executing']))

    def test_no_autoaccept(self):
        self.assertFalse(control.permits(self.workflow, 'verifying', 'accepted', ['independent_adjudication']))
        self.assertFalse(control.permits(self.workflow, 'awaiting_review', 'accepted', []))
        self.assertTrue(control.permits(self.workflow, 'awaiting_review', 'accepted', ['independent_adjudication']))

    def test_no_reopen(self):
        self.assertFalse(control.permits(self.workflow, 'accepted', 'replanning', []))

    def test_blocked_replan(self):
        self.assertTrue(control.permits(self.workflow, 'blocked', 'replanning', []))


if __name__ == '__main__':
    unittest.main()

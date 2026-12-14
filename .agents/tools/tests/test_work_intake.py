"""Contratos del refinamiento, no de autorización externa."""
import copy
from pathlib import Path
import sys
import unittest

import jsonschema

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / '.agents/tools'))
import work_intake as control


class IntakeTests(unittest.TestCase):
    def setUp(self):
        self.backlog = control.load(ROOT, control.BACKLOG)
        self.tasks = control.load(ROOT, control.TASKS)
        self.index = control.validate(ROOT, self.backlog)

    def test_coverage(self):
        r = control.check(ROOT)
        self.assertEqual((r['items'], r['tasks'], r['contract_units'], r['aie']),
                         (19, 32, 13, 24))
        self.assertEqual(r['ready_tasks'], [])
        self.assertFalse(r['authority_verified'])

    def test_worker_views(self):
        for n, count in [(1, 10), (2, 10), (3, 6)]:
            r = control.view(ROOT, self.backlog, f'XPR-WORKER-{n:02}')
            self.assertEqual(len(r['candidate_tasks']), count)
            self.assertEqual(r['ready_tasks'], [])
            self.assertFalse(r['authority_verified'])

    def test_missing_unit(self):
        self.backlog['items'].pop(0)
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.backlog)

    def test_duplicate_unit(self):
        item = copy.deepcopy(self.backlog['items'][0])
        item['id'] = 'XPR-PBI-ASIS-R99'
        self.backlog['items'].append(item)
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.backlog)

    def test_unknown_feature(self):
        self.backlog['items'][0]['feature_id'] = 'unknown'
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.backlog)

    def test_missing_control_line(self):
        for item in self.backlog['items']:
            item['source_ids'] = [x for x in item['source_ids'] if x != 'RKU-03']
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.backlog)

    def test_pbi_cycle(self):
        self.backlog['items'][0]['dependencies'] = [self.backlog['items'][0]['id']]
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.backlog)

    def test_no_authority_from_record(self):
        self.backlog['items'][0]['authorization'] = 'authorized'
        with self.assertRaises(jsonschema.ValidationError):
            control.validate(ROOT, self.backlog)

    def test_no_assignee(self):
        self.tasks['items'][0]['assignee'] = 'XPR-WORKER-01'
        with self.assertRaises(jsonschema.ValidationError):
            control.validate_tasks(ROOT, self.index, self.tasks)

    def test_no_write_scope(self):
        self.tasks['items'][0]['write_scope'] = ['source/']
        with self.assertRaises(jsonschema.ValidationError):
            control.validate_tasks(ROOT, self.index, self.tasks)

    def test_missing_task_dependency(self):
        self.tasks['items'][0]['dependencies'] = ['missing']
        with self.assertRaises(ValueError):
            control.validate_tasks(ROOT, self.index, self.tasks)

    def test_task_cycle(self):
        self.tasks['items'][0]['dependencies'] = [self.tasks['items'][1]['id']]
        with self.assertRaises(ValueError):
            control.validate_tasks(ROOT, self.index, self.tasks)

    def test_unknown_skill(self):
        self.tasks['items'][0]['skills'].append('unknown')
        with self.assertRaises(ValueError):
            control.validate_tasks(ROOT, self.index, self.tasks)

    def test_path_traversal(self):
        self.backlog['items'][0]['context_paths'].append('../README.md')
        with self.assertRaises(ValueError):
            control.validate(ROOT, self.backlog)

    def test_context_seven_layers(self):
        r = control.context(ROOT, self.backlog, 'XPR-TSK-ASIS-R02-01')
        self.assertEqual(set(r['layers']), {'authority', 'project', 'role',
                         'task', 'skill', 'evidence', 'execution'})
        self.assertEqual(r['layers']['authority']['write_scope'], [])
        self.assertFalse(r['ready'])
        self.assertFalse(r['authority_verified'])
        self.assertEqual(r['pbi_id'], 'XPR-PBI-ASIS-R02')

    def test_context_preserves_contract_identity(self):
        r = control.context(ROOT, self.backlog, 'XPR-TSK-ASIS-D02-01')
        a = r['layers']['authority']['contract_reference']
        self.assertEqual(a['assignment'], 'XPR-W02-A0001')
        self.assertEqual(a['sha256'],
                         '22d51396372691b5cc5bab60d9794544be12189f2acc906e6439a8548d9a1979')

    def test_dependencies_in_context(self):
        r = control.context(ROOT, self.backlog, 'XPR-TSK-ASIS-R02-02')
        self.assertEqual(r['layers']['execution']['dependencies'],
                         ['XPR-TSK-ASIS-R02-01'])


if __name__ == '__main__':
    unittest.main()

"""Contratos de control de concurrencia y migración documental local."""
import copy
import json
import re
import subprocess
import unittest
from pathlib import Path

import sys
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / ".agents/tools"))
import knowledge_index as k
import workspace as ws

ROOT = Path(__file__).resolve().parents[1]
RUN = ROOT / 'research/runs/coord-activity-control'


class ActivityControlTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.control = json.loads((RUN / 'worker-control.json').read_text())
        cls.migration = json.loads((RUN / 'migration-map.json').read_text())
        cls.base = cls.migration['base']
        cls.moves = {row['source']: row for row in cls.migration['moves']}

    def test_workers_not_dispatched(self):
        self.assertTrue(self.control['no_new_dispatch'])
        self.assertEqual(len(self.control['workers']), 3)
        activities = []
        for worker in self.control['workers']:
            self.assertEqual(worker['dispatch_state'], 'not_dispatched')
            self.assertEqual(worker['runtime_state'], 'not_observed')
            for activity in worker['backlog']:
                self.assertEqual(activity['status'], 'identified_not_dispatched')
                self.assertTrue(activity['acceptance'] and activity['dependency'])
                activities.append(activity['id'])
        self.assertEqual(len(activities), len(set(activities)))

    def test_desktop_report_not_integrated(self):
        worker = self.control['workers'][1]
        self.assertEqual(worker['last_reported'], 'inc-0015')
        self.assertEqual(worker['last_integrated_candidate'], 'inc-0014')
        # No confundir el SHA reportado con un objeto local autenticado.
        self.assertNotEqual(subprocess.run(['git', '-C', str(ROOT), 'merge-base',
                            '--is-ancestor', worker['local_head'], 'HEAD'],
                            capture_output=True).returncode, 0)

    def test_ownership_mapping_not_new_permission(self):
        paths = []
        for worker in self.control['workers']:
            for item in worker['ownership']:
                old = item['original']
                target = self.moves.get(old, {}).get('target', old)
                self.assertEqual(item['documentary_destination'], target)
                if old in self.moves:
                    self.assertIn('original_only', item['authorization'])
                paths.append(old)
        self.assertEqual(len(paths), len(set(paths)))

    def test_every_migration_preimage_and_postimage(self):
        for row in self.migration['moves']:
            raw = k.blob(ROOT, self.base, row['source'])
            self.assertEqual(k.sha(raw), row['before_sha256'])
            self.assertEqual(len(raw), row['before_size'])
            self.assertFalse((ROOT / row['source']).exists())
            new = (ROOT / row['target']).read_bytes()
            self.assertEqual(k.sha(new), row['after_sha256'])
            self.assertEqual(len(new), row['after_size'])
        self.assertFalse((ROOT / 'doc/channel').exists())
        self.assertFalse((ROOT / 'doc/project_manager').exists())
        for row in self.migration['retired']:
            self.assertEqual(k.sha(k.blob(ROOT, self.base, row['source'])),
                             row['before_sha256'])
            self.assertFalse((ROOT / row['target']).exists())

    def test_management_names_and_persistent_ids(self):
        reg = json.loads((ROOT / k.REGISTRY).read_text())
        prior = json.loads(k.blob(ROOT, self.base, k.REGISTRY))
        after = {d['id']: d for d in reg['documents']}
        for old in prior['documents']:
            current = after[old['id']]
            self.assertEqual(current['path'], self.moves.get(old['path'], {}).get(
                             'target', old['path']))
            self.assertTrue({u['id'] for u in old['units']} <=
                            {u['id'] for u in current['units']})
        records = json.loads((ROOT/k.RECORDS).read_text())['records']
        for record in records:
            self.assertRegex(Path(record['path']).name,
                             r'^'+record['id'].lower()+r'-[a-z0-9-]+\.rst$')

    def test_diagram_versions_and_render_state(self):
        rows = json.loads((RUN/'diagram-versions.json').read_text())
        self.assertEqual(len(rows), len({r['id'] for r in rows}))
        self.assertEqual({r['path'] for r in rows}, {
            p.relative_to(ROOT).as_posix() for p in (ROOT/'doc').rglob('*.puml')})
        for r in rows:
            self.assertRegex(r['version'], r'^\d+\.\d+\.\d+$')
            path = ROOT/r['path']
            self.assertEqual(k.sha(path.read_bytes()), r['sha256'])
            self.assertEqual(path.read_text().count('@startuml'), 1)
            self.assertEqual(path.read_text().count('@enduml'), 1)
            if r['render']=='pending':
                self.assertFalse(path.with_suffix('.svg').exists())

    def test_relocations_reject_identity_tampering(self):
        history = set(ws.git(ROOT, 'rev-list', 'HEAD').splitlines())
        policy = json.loads((ROOT/ws.EVOLUTION_POLICY).read_text())
        source, row = next(iter(policy['document_relocations'].items()))
        ws.validate_relocations(ROOT, history, {source: row})
        bad = copy.deepcopy(row)
        bad['source']['sha256'] = '0'*64
        with self.assertRaisesRegex(ValueError, 'preimagen'):
            ws.validate_relocations(ROOT, history, {source: bad})
        bad = copy.deepcopy(row)
        bad['active']['sha256'] = '0'*64
        with self.assertRaisesRegex(ValueError, 'postimagen'):
            ws.validate_relocations(ROOT, history, {source: bad})
        bad = copy.deepcopy(row)
        bad['target'] = 'doc/../.agents/tools/workspace.py'
        with self.assertRaisesRegex(ValueError, 'inválido'):
            ws.validate_relocations(ROOT, history, {source: bad})


if __name__ == '__main__':
    unittest.main()

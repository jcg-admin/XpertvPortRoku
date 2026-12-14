"""Contratos de recuperación y controles discriminantes del índice modular."""
from copy import deepcopy
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
import sys
from pathlib import Path as _ToolPath
sys.path.insert(0, str(_ToolPath(__file__).resolve().parents[1]))

import knowledge_index as k


class KnowledgeIndexTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.registry = json.loads((k.ROOT/k.REGISTRY).read_text())
        cls.index = k.build(k.ROOT, cls.registry)

    def test_regeneration(self):
        self.assertEqual(k.json_bytes(self.index), (k.ROOT/k.INDEX).read_bytes())

    def test_exact_coverage(self):
        by_id = {u['id']: u for u in self.index['units']}
        for doc in self.index['documents']:
            data = ''.join(k.extract(k.ROOT, by_id[u]) for u in doc['units'])
            self.assertEqual(data.encode(), k.blob(k.ROOT,
                             self.index['source_revision'], doc['path']))

    def test_duplicate_document(self):
        reg = deepcopy(self.registry)
        reg['documents'][1]['id'] = reg['documents'][0]['id']
        with self.assertRaisesRegex(ValueError, 'Documento duplicado'):
            k.build(k.ROOT, reg)

    def test_duplicate_unit(self):
        reg = deepcopy(self.registry)
        reg['documents'][1]['units'][0]['id'] = reg['documents'][0]['units'][0]['id']
        with self.assertRaisesRegex(ValueError, 'Unidad duplicada'):
            k.build(k.ROOT, reg)

    def test_missing_document(self):
        reg = deepcopy(self.registry)
        reg['documents'].pop()
        with self.assertRaisesRegex(ValueError, 'Población RST distinta'):
            k.build(k.ROOT, reg)

    def test_gap(self):
        reg = deepcopy(self.registry)
        reg['documents'][0]['units'][0]['first'] = 2
        with self.assertRaises(ValueError):
            k.build(k.ROOT, reg)

    def test_digest_tampering(self):
        u = deepcopy(self.index['units'][0])
        u['sha256'] = '0'*64
        with self.assertRaisesRegex(ValueError, 'Unidad alterada'):
            k.extract(k.ROOT, u)

    def test_relation_invalid(self):
        records = deepcopy(self.index['management_records'])
        r = next(r for r in records if r['kind'] == 'application')
        r['relations'][0]['target'] = 'XPR-LL-9999'
        with self.assertRaisesRegex(ValueError, 'Relación sin destino'):
            k.validate_records(records)

    def test_state_invalid(self):
        records = deepcopy(self.index['management_records'])
        records[0]['states']['authorization'] = 'verified_local'
        with self.assertRaisesRegex(ValueError, 'Estado inválido'):
            k.validate_records(records)

    def test_application_context(self):
        d = k.context(k.ROOT, self.index, 'XPR-LA-0003')
        self.assertEqual(d['management']['id'], 'XPR-LA-0003')
        self.assertEqual(d['related_records'][0]['id'], 'XPR-LL-0004')
        lesson = k.context(k.ROOT, self.index, 'XPR-LL-0004')
        self.assertEqual({r['id'] for r in lesson['related_records']},
                         {'XPR-LA-0003', 'XPR-LA-0004'})
        self.assertEqual(k.context(k.ROOT, self.index, 'LE-03'), lesson)
        u = k.context(k.ROOT, self.index, d['units'][0]['id'])
        self.assertIn('2,302', u['text'])

    def test_evidence_integrity(self):
        for record in self.index['management_records']:
            e = record['evidence']
            raw = k.blob(k.ROOT, e['revision'], e['path'])
            self.assertEqual(k.sha(raw), e['sha256'])
            self.assertEqual(len(raw), e['size_bytes'])

    def test_query(self):
        a = k.search(k.ROOT, self.index, 'recuperación incremental', 5)
        b = k.search(k.ROOT, self.index, 'recuperacion incremental', 5)
        self.assertEqual(a, b)
        self.assertTrue(a)
        self.assertTrue(any('recovery' in r['path'] or 'lesson' in r['path']
                            for r in a))

    def test_unknown_identity(self):
        with self.assertRaisesRegex(ValueError, 'Identidad desconocida'):
            k.context(k.ROOT, self.index, 'XPR-KU-99999')

    def test_path_traversal(self):
        self.assertFalse(k.path_ok('doc/../secret'))
        self.assertFalse(k.path_ok('/doc/index.rst'))

    def test_persistent_identity_after_move(self):
        # Fixture aislado: mover bytes en una nueva revisión no renumera.
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            def git(*args):
                return subprocess.check_output(['git', '-C', folder, *args],
                                               stderr=subprocess.DEVNULL)
            git('init', '-q')
            git('config', 'user.name', 'Fixture')
            git('config', 'user.email', 'fixture@example.invalid')
            (root/'doc').mkdir()
            (root/'doc/a.rst').write_text('Ejemplo\n=======\n\nContenido.\n')
            (root/k.RECORDS).parent.mkdir(parents=True)
            (root/k.RECORDS).write_text('{"records": []}\n')
            (root/k.STATUS_VIEW).parent.mkdir(parents=True)
            (root/k.STATUS_VIEW).write_bytes(k.render_status([]))
            git('add', '.'); git('commit', '-qm', 'Fixture')
            first = git('rev-parse', 'HEAD').decode().strip()
            r = k.initial_registry(root, first)
            before = k.build(root, r)
            git('mv', 'doc/a.rst', 'doc/b.rst')
            git('commit', '-qm', 'Move fixture')
            r['source_revision'] = git('rev-parse', 'HEAD').decode().strip()
            moved = next(d for d in r['documents'] if d['path'] == 'doc/a.rst')
            moved['path'] = 'doc/b.rst'
            after = k.build(root, r)
            self.assertEqual(before['documents'][0]['id'], after['documents'][0]['id'])
            self.assertEqual(before['units'][0]['id'], after['units'][0]['id'])
            self.assertEqual(before['units'][0]['sha256'], after['units'][0]['sha256'])
            self.assertEqual(k.extract(root, before['units'][0]),
                             k.extract(root, after['units'][0]))


if __name__ == '__main__':
    unittest.main()

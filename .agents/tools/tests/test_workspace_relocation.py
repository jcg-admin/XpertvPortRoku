"""Contratos discriminantes de traslado; no autorizan publicación."""
from copy import deepcopy
import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import workspace as ws


class RelocationContracts(unittest.TestCase):
    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name).resolve()
        self.source = 'research/example.json'
        self.target = '.agents/workspace/example-domain/runs/example.json'
        self.rev = 'a' * 40
        self.raw = b'original\n'
        self.file = self.root / self.target
        self.file.parent.mkdir(parents=True)
        self.file.write_bytes(self.raw)
        self.moves = {self.source: dict(target=self.target,
                      source_revision=self.rev, source=ws.identity(self.raw),
                      active=ws.identity(self.raw))}
        self.mock = patch.object(ws, 'blob_bytes', return_value=self.raw)
        self.mock.start()
        self.addCleanup(self.mock.stop)

    def check(self):
        ws.validate_relocations(self.root, {self.rev}, self.moves,
                                workspace=True)

    def test_valid(self):
        self.check()

    def test_old_path_not_allowed(self):
        p = self.root / self.source
        p.parent.mkdir()
        p.write_bytes(self.raw)
        with self.assertRaisesRegex(ValueError, 'anterior'):
            self.check()

    def test_changed_current(self):
        self.file.write_bytes(b'changed')
        with self.assertRaisesRegex(ValueError, 'postimagen'):
            self.check()

    def test_changed_preimage(self):
        self.moves[self.source]['source']['sha256'] = '0' * 64
        with self.assertRaisesRegex(ValueError, 'preimagen'):
            self.check()

    def test_missing_revision(self):
        self.moves[self.source]['source_revision'] = 'b' * 40
        with self.assertRaisesRegex(ValueError, 'revisión'):
            self.check()

    def test_outside_scope(self):
        self.moves[self.source]['target'] = 'build/example.json'
        with self.assertRaisesRegex(ValueError, 'alcance'):
            self.check()

    def test_no_new_csharp_exception(self):
        self.moves['research/other.cs'] = self.moves.pop(self.source)
        with self.assertRaisesRegex(ValueError, 'publicable'):
            self.check()

    def test_duplicate_destination(self):
        self.moves['research/other.json'] = deepcopy(self.moves[self.source])
        with self.assertRaisesRegex(ValueError, 'ambiguo'):
            self.check()

    def test_traversal(self):
        self.moves[self.source]['target'] = '.agents/tools/../example.json'
        with self.assertRaisesRegex(ValueError, 'inválido'):
            self.check()

    def test_legacy_document_rule_unchanged(self):
        with self.assertRaisesRegex(ValueError, 'alcance'):
            ws.validate_relocations(self.root, {self.rev}, self.moves)

    def test_workspace_refinement(self):
        root = ws.ROOT
        folder = root / 'doc/project-management/planning/backlog'
        pbi = {x['id'] for x in json.loads((folder /
               'coordination-backlog.json').read_text())['items']}
        rows = json.loads((folder / 'workspace-refinement.json').read_text())['items']
        self.assertEqual(len(rows), 20)
        self.assertEqual({x['id'] for x in rows},
                         {f'WSP-{i:02}' for i in range(1, 21)})
        self.assertTrue(all(x['pbi_id'] in pbi for x in rows))


if __name__ == '__main__':
    unittest.main()

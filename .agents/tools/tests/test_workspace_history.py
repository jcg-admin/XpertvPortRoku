"""Contratos de recuperación versionada del registro BLD-F01."""
import json
import subprocess
import unittest
import sys
from pathlib import Path as _ToolPath
sys.path.insert(0, str(_ToolPath(__file__).resolve().parents[1]))
from unittest.mock import patch

import workspace as ws


class HistoricalRecordTest(unittest.TestCase):
    def setUp(self):
        self.root = ws.ROOT
        self.folder = self.root / ws.BASE / 'artifact-qualification'
        self.history = set(ws.git(self.root, 'rev-list', 'HEAD').splitlines())
        data = json.loads((self.folder / 'manifest.json').read_text())
        self.item = next(i for i in data['artifacts']
                         if i['path'] == 'build/node-tools.sh')
        self.path = self.root / self.item['path']

    def test_actual_global_workspace(self):
        activities, records = ws.verify(self.root, 'HEAD', ws.identity(
            (self.root / ws.EVOLUTION_POLICY).read_bytes())['sha256'])
        self.assertGreater(activities, 0)
        self.assertGreater(records, 0)

    def test_exact_record(self):
        ws.verify_artifact_bytes(self.root, self.path, self.item, self.history)

    def test_wrong_declared_revision(self):
        item = dict(self.item, revision=ws.git(self.root, 'rev-parse', 'HEAD').strip())
        with self.assertRaises(ValueError):
            ws.verify_artifact_bytes(self.root, self.path, item, self.history)

    def test_missing_historical_revision(self):
        with self.assertRaises(ValueError):
            ws.verify_artifact_bytes(self.root, self.path, self.item,
                                     self.history - {'5650277f8bdb12a88536b7eaa0b4b86912c12211'})

    def test_corrupted_historical_blob(self):
        original = subprocess.check_output
        def substitute(args, **kwargs):
            if args[-1].startswith('5650277f8bdb12a88536b7eaa0b4b86912c12211:'):
                return b'x' * self.item['size']
            return original(args, **kwargs)
        with patch.object(ws.subprocess, 'check_output', side_effect=substitute):
            with self.assertRaises(ValueError):
                ws.verify_artifact_bytes(self.root, self.path, self.item, self.history)

    def test_corrupted_current_bytes(self):
        original = type(self.path).read_bytes
        def substitute(path):
            data = original(path)
            return b'x' * len(data) if path == self.path else data
        with patch.object(type(self.path), 'read_bytes', substitute):
            with self.assertRaises(ValueError):
                ws.verify_artifact_bytes(self.root, self.path, self.item, self.history)

    def test_verifier_historical_identity(self):
        manifest = self.root / ws.BASE / 'workspace-integrity' / 'manifest.json'
        item = next(i for i in json.loads(manifest.read_text())['artifacts']
                    if i['path'] == 'research/workspace.py')
        ws.verify_artifact_bytes(self.root, self.root / item['path'], item,
                                 self.history)

    def test_missing_current_file(self):
        with patch.object(type(self.path), 'read_bytes',
                          side_effect=FileNotFoundError('archivo perdido')):
            with self.assertRaises(FileNotFoundError):
                ws.verify_artifact_bytes(self.root, self.path, self.item,
                                         self.history)

    def test_unrelated_record_cannot_use_exception(self):
        item = dict(self.item, id='other-record')
        with self.assertRaises(ValueError):
            ws.verify_artifact_bytes(self.root, self.path, item, self.history)

    def test_evolved_document_records(self):
        manifest = self.root / ws.BASE / 'build-engineering' / 'manifest.json'
        items = json.loads(manifest.read_text())['artifacts']
        for item in items:
            if item['path'] in {
                'doc/channel/build-engineering.rst',
                'doc/channel/build-dependencies.rst',
                '.agents/workspace/build-engineering/findings/result.md',
            }:
                ws.verify_artifact_bytes(self.root, self.root / item['path'],
                                         item, self.history)

    def test_evolved_document_wrong_revision(self):
        manifest = self.root / ws.BASE / 'build-engineering' / 'manifest.json'
        item = next(i for i in json.loads(manifest.read_text())['artifacts']
                    if i['path'] == 'doc/channel/build-engineering.rst')
        bad = dict(item, revision=ws.git(self.root, 'rev-parse', 'HEAD').strip())
        with self.assertRaises(ValueError):
            ws.verify_artifact_bytes(self.root, self.root / item['path'],
                                     bad, self.history)


    def test_all_adjudicated_records(self):
        policy = ws.evolution_policy(self.root, self.history)
        self.assertGreaterEqual(len(policy), 9)
        for entry in policy.values():
            item = entry['record']
            ws.verify_artifact_bytes(self.root, self.root / item['path'],
                                     item, self.history, policy)

    def test_versioned_paths_preserved(self):
        policy = ws.evolution_policy(self.root, self.history)
        for name in ('desktop-build-resource', 'roku-build-reconstruction'):
            folder = self.root / ws.BASE / name
            data = ws.inspect(self.root, folder, self.history, policy)
            groups = {}
            for row in data['artifacts']:
                groups.setdefault(row['path'], []).append(row)
            repeated = [v for v in groups.values() if len(v) > 1]
            self.assertTrue(repeated)
            for group in repeated:
                self.assertEqual(len(group), len({(r['revision'], r['sha256'])
                                                  for r in group}))

    def test_ordinary_record_checks_historical_bytes(self):
        policy = ws.evolution_policy(self.root, self.history)
        folder = self.root / ws.BASE / 'roku-build-reconstruction'
        rows = json.loads((folder / 'manifest.json').read_text())['artifacts']
        item = next(r for r in rows if r['id'] not in policy
                    and r['path'].endswith('integration-contract.json'))
        path = self.root / item['path']
        ws.verify_artifact_bytes(self.root, path, item, self.history, policy)
        original = ws.blob_bytes
        def substitute(root, rev, rel):
            if rev == item['revision'] and rel == item['path']:
                return b'corrupt historical bytes'
            return original(root, rev, rel)
        with patch.object(ws, 'blob_bytes', side_effect=substitute):
            with self.assertRaisesRegex(ValueError, 'histórica distinta'):
                ws.verify_artifact_bytes(self.root, path, item, self.history, policy)

    def test_active_commit_not_automatically_admitted(self):
        original = ws.blob_bytes
        def substitute(root, rev, rel):
            if rev == 'HEAD' and rel == self.item['path']:
                return b'unapproved committed version'
            return original(root, rev, rel)
        with patch.object(ws, 'blob_bytes', side_effect=substitute):
            with self.assertRaisesRegex(ValueError, 'no autorizada'):
                ws.verify_artifact_bytes(self.root, self.path, self.item,
                                         self.history)

    def test_modified_historical_record(self):
        for field, value in [('sha256', '0'*64), ('role', 'substituted')]:
            with self.subTest(field=field), self.assertRaises(ValueError):
                ws.verify_artifact_bytes(self.root, self.path,
                                         dict(self.item, **{field: value}),
                                         self.history)

    def test_policy_not_committed(self):
        original = ws.blob_bytes
        def substitute(root, rev, rel):
            if rel == ws.EVOLUTION_POLICY:
                return b'{}'
            return original(root, rev, rel)
        with patch.object(ws, 'blob_bytes', side_effect=substitute):
            with self.assertRaisesRegex(ValueError, 'no confirmada'):
                ws.evolution_policy(self.root, self.history)

    def test_indirect_path(self):
        with self.assertRaisesRegex(ValueError, 'ruta indirecta'):
            ws.verify_artifact_bytes(self.root, self.path.parent / '..' /
                                     'build' / 'node-tools.sh', self.item,
                                     self.history)

    def test_independent_authorization_required(self):
        with self.assertRaisesRegex(ValueError, 'independiente'):
            ws.verify(self.root, 'HEAD')
        with self.assertRaisesRegex(ValueError, 'autorización distinto'):
            ws.verify(self.root, 'HEAD', '0'*64)


if __name__ == '__main__':
    unittest.main()

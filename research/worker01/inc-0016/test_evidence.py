"""Contratos A04: admisión y rechazo de evidencia, sin simular producto."""
import json
from pathlib import Path
import shutil
import tempfile
import unittest
from unittest.mock import patch

from evaluate import (GROUPS, audio_pid, evaluate, rows, verify_programs,
                      source)

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]


class EvidenceTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.programs = self.root/'programs'
        self.logs = self.root/'logs'
        shutil.copytree(HERE/'programs', self.programs)
        shutil.copytree(HERE/'logs', self.logs)

    def test_real_complete_evidence(self):
        result = evaluate(ROOT, self.programs, self.logs)
        self.assertEqual(result['executed_contracts'], 14)
        self.assertEqual(result['observation_records'], 58)
        self.assertEqual(set(result['cases']),
                         {f'SK{i:02}' for i in range(1,6)} |
                         {f'AT{i:02}' for i in range(1,6)} |
                         {f'AS{i:02}' for i in range(1,5)})

    def test_source_mutation_is_rejected(self):
        # Se altera un doble de la lectura Git, no el archivo productivo.
        def altered(repo, name, revision):
            return source(repo, name, revision) + b"\n' mutation\n"
        with patch('evaluate.source', altered):
            with self.assertRaisesRegex(ValueError, 'identity:.*Git'):
                verify_programs(ROOT, self.programs)

    def test_missing_source_identity_is_rejected(self):
        path = self.programs/'manifest.json'
        manifest = json.loads(path.read_text())
        manifest['sources'].pop(next(iter(manifest['sources'])))
        path.write_text(json.dumps(manifest))
        with self.assertRaisesRegex(ValueError, 'source inventory'):
            verify_programs(ROOT, self.programs)

    def test_wrong_fixture_prefix_is_rejected(self):
        path = self.programs/'manifest.json'
        manifest = json.loads(path.read_text())
        manifest['fixtures']['remaining']['prefix_sha256'] = '0'*64
        path.write_text(json.dumps(manifest))
        with self.assertRaisesRegex(ValueError, 'identity: remaining prefix'):
            verify_programs(ROOT, self.programs)

    def test_program_mutation_is_rejected(self):
        path = self.programs/'task.brs'
        path.write_bytes(path.read_bytes()+b"\n' mutation\n")
        with self.assertRaisesRegex(ValueError, 'identity: task.brs'):
            verify_programs(ROOT, self.programs)

    def test_wrong_parent_is_rejected(self):
        path = self.programs/'manifest.json'
        manifest = json.loads(path.read_text())
        manifest['revision'] = '0'*40
        path.write_text(json.dumps(manifest))
        with self.assertRaisesRegex(ValueError, 'parent revision'):
            verify_programs(ROOT, self.programs)

    def test_missing_result_is_rejected(self):
        path = self.logs/'seek.log'
        lines = path.read_text().splitlines()
        path.write_text('\n'.join(line for line in lines if 'SK05-untagged-playing' not in line)+'\n')
        with self.assertRaisesRegex(ValueError, 'incomplete'):
            rows(self.logs, 'seek')

    def test_duplicate_result_is_rejected(self):
        path = self.logs/'barrier.log'
        path.write_bytes(path.read_bytes()+path.read_bytes())
        with self.assertRaisesRegex(ValueError, 'duplicate'):
            rows(self.logs, 'barrier')

    def test_nonzero_and_stderr_are_rejected(self):
        path = self.logs/'task.exit'
        path.write_text('1\n')
        with self.assertRaisesRegex(ValueError, 'exit'):
            rows(self.logs, 'task')
        path.write_text('0\n')
        (self.logs/'task.err').write_text('synthetic diagnostic\n')
        with self.assertRaisesRegex(ValueError, 'stderr'):
            rows(self.logs, 'task')

    def test_crc_mutation_is_rejected(self):
        entry = rows(self.logs, 'transport')[0]
        entry['packet'][20] ^= 1
        with self.assertRaises((AssertionError, ValueError)):
            audio_pid(entry)

    def test_observation_mutation_is_rejected(self):
        path = self.logs/'seek.log'
        lines = path.read_text().splitlines()
        for i,line in enumerate(lines):
            if line.startswith('@') and 'SK02-repeat' in line:
                value = json.loads(line[1:])
                value['seek'] = 12
                lines[i] = '@'+json.dumps(value)
        path.write_text('\n'.join(lines)+'\n')
        with self.assertRaisesRegex(ValueError, 'SK02 oracle failed'):
            evaluate(ROOT, self.programs, self.logs)


if __name__ == '__main__':
    unittest.main()

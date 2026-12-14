"""Contratos dirigidos de custodia: datos sintéticos, ejecución simulada."""
import contextlib
import hashlib
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import offline_provision as op


class PayloadCustodyTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.payload = self.root / 'payload'
        self.name = 'binary/plantuml-1.2025.4.jar'
        self.original = self.payload / self.name
        self.original.parent.mkdir(parents=True)
        self.raw = b'custody original synthetic'
        self.other = b'custody replacement synthetic'
        self.original.write_bytes(self.raw)
        self.digest = hashlib.sha256(self.raw).hexdigest()
        self.plan = self.root / 'plan.json'
        self.plan.write_text(json.dumps({
            'required_unique': 1,
            'entries': [{'file': self.name, 'lots': ['plantuml'],
                         'hashes': {'sha256': self.digest}}],
            'lots': {'plantuml': {'count': 1, 'files': [self.name]}},
        }))
        self.approval = {
            'plan_sha256': hashlib.sha256(self.plan.read_bytes()).hexdigest(),
            'entries': {self.name: {'sha256': self.digest,
                'disposition': 'approved_for_internal_use',
                'license': 'synthetic', 'notice_reference': 'synthetic'}},
        }
        self.dest = self.root / 'dest'
        self.addCleanup(patch.stopall)
        patch.object(op, 'PLAN', self.plan).start()
        patch.object(op, 'check_host_approval', return_value={}).start()
        self.probe = patch.object(op, 'admit_profile').start()
        self.runner = patch.object(op, 'run', return_value='').start()

    def provision(self):
        op.provision('plantuml', self.payload, self.approval, self.dest)

    def copied(self):
        return (self.dest / Path(self.name).name).read_bytes()

    def test_stable_payload(self):
        self.provision()
        self.assertEqual(self.copied(), self.raw)
        self.assertEqual(self.runner.call_count, 3)

    def test_replacement_after_verification(self):
        original_check = op.check_lot
        def changed(*args, **kwargs):
            result = original_check(*args, **kwargs)
            if args[2] == self.payload:
                self.original.write_bytes(self.other)
            return result
        with patch.object(op, 'check_lot', side_effect=changed):
            with self.assertRaises(ValueError):
                self.provision()
        self.runner.assert_not_called()
        self.probe.assert_not_called()
        self.assertFalse(self.dest.exists())

    def test_source_replacement_during_profile_probe(self):
        self.probe.side_effect = lambda *args: self.original.write_bytes(self.other)
        self.provision()
        self.assertEqual(self.copied(), self.raw)
        self.assertEqual(self.original.read_bytes(), self.other)
        self.assertEqual(self.runner.call_count, 3)

    def test_stage_replacement_during_profile_probe(self):
        original_stage = op.verified_stage
        @contextlib.contextmanager
        def stage_with_mutation(*args, **kwargs):
            with original_stage(*args, **kwargs) as stage:
                self.probe.side_effect = lambda *unused: (
                    stage / self.name).write_bytes(self.other)
                yield stage
        with patch.object(op, 'verified_stage', stage_with_mutation):
            with self.assertRaises(ValueError):
                self.provision()
        self.runner.assert_not_called()
        self.assertFalse(self.dest.exists())

    def test_license_failure_precedes_probe(self):
        self.approval['entries'][self.name]['disposition'] = 'pending'
        with self.assertRaises(ValueError):
            self.provision()
        self.probe.assert_not_called()
        self.runner.assert_not_called()
        self.assertFalse(self.dest.exists())

    def test_missing_source_precedes_probe(self):
        self.original.unlink()
        with self.assertRaises(ValueError):
            self.provision()
        self.probe.assert_not_called()
        self.runner.assert_not_called()
        self.assertFalse(self.dest.exists())

    def test_inventory_change_during_probe(self):
        self.probe.side_effect = lambda *args: self.plan.write_bytes(
            self.plan.read_bytes() + b' ')
        with self.assertRaises(ValueError):
            self.provision()
        self.runner.assert_not_called()
        self.assertFalse(self.dest.exists())


if __name__ == '__main__':
    unittest.main(verbosity=2)

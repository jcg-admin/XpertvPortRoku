"""Contratos de frontera: sólo datos sintéticos y consumidores simulados."""
import contextlib
import hashlib
import io
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

import acquire_x02 as receiver
import offline_provision as op


class ConsumerSnapshotTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.plan = self.root / 'inventory.json'
        self.payload = self.root / 'payload'
        self.payload.mkdir()
        self.dest = self.root / 'destination'
        self.approval = self.root / 'approval.json'
        self.data = b'synthetic original'
        digest = hashlib.sha256(self.data).hexdigest()
        (self.payload / 'fixture').write_bytes(self.data)
        self.document = {
            'required_unique': 1,
            'entries': [{'file': 'fixture', 'lots': ['plantuml'],
                         'hashes': {'sha256': digest}}],
            'lots': {'plantuml': {'count': 1, 'files': ['fixture']}},
        }
        self.decision = {'entries': {'fixture': {
            'sha256': digest, 'disposition': 'approved_for_internal_use',
            'license': 'synthetic', 'notice_reference': 'synthetic'}}}
        self.write_plan(json.dumps(self.document))
        self.addCleanup(patch.stopall)
        patch.object(op, 'PLAN', self.plan).start()

    def write_plan(self, raw):
        self.plan.write_text(raw, encoding='utf-8')
        self.decision['plan_sha256'] = hashlib.sha256(
            self.plan.read_bytes()).hexdigest()
        self.approval.write_text(json.dumps(self.decision), encoding='utf-8')

    def cli(self, check=True):
        args = ['offline_provision', 'plantuml', str(self.payload),
                str(self.approval), str(self.dest), '--approval-sha256',
                hashlib.sha256(self.approval.read_bytes()).hexdigest()]
        if check:
            args.append('--check-only')
        with patch.object(sys, 'argv', args):
            op.main()

    def check_rejected(self, check=True):
        out = io.StringIO()
        with patch.object(op, 'provision') as consumer:
            with contextlib.redirect_stdout(out):
                with self.assertRaises(ValueError):
                    self.cli(check)
            consumer.assert_not_called()
        self.assertEqual(out.getvalue(), '')
        self.assertFalse(self.dest.exists())

    def test_duplicate_root_check(self):
        self.write_plan(json.dumps(self.document).replace(
            '"required_unique": 1', '"required_unique": 999, "required_unique": 1'))
        self.check_rejected()

    def test_duplicate_nested_stage(self):
        self.write_plan(json.dumps(self.document).replace(
            '"count": 1', '"count": 999, "count": 1'))
        self.check_rejected(False)

    def test_same_rejection_as_receiver(self):
        self.write_plan(json.dumps(self.document).replace(
            '"count": 1', '"count": false, "count": 1'))
        with self.assertRaises(ValueError):
            receiver.parse_inventory(self.plan.read_bytes())
        self.check_rejected()

    def test_change_before_check(self):
        # El documento interpretado cambia durante la selección/verificación.
        original = op.check_lot
        def changed(*args, **kwargs):
            result = original(*args, **kwargs)
            self.plan.write_bytes(self.plan.read_bytes() + b' ')
            return result
        with patch.object(op, 'check_lot', side_effect=changed):
            self.check_rejected()

    def test_change_after_stage(self):
        original = op.verified_stage
        @contextlib.contextmanager
        def changed(*args, **kwargs):
            with original(*args, **kwargs) as stage:
                self.plan.write_bytes(self.plan.read_bytes() + b' ')
                yield stage
        with patch.object(op, 'verified_stage', changed):
            self.check_rejected(False)

    def test_direct_provision_checks_before_profile_probe(self):
        self.write_plan(json.dumps(self.document).replace(
            '"required_unique": 1', '"required_unique": 999, "required_unique": 1'))
        with patch.object(op, 'check_host_approval', return_value={}), \
                patch.object(op, 'admit_profile', side_effect=ValueError('probe')) as probe:
            with self.assertRaises(ValueError):
                op.provision('plantuml', self.payload, self.decision, self.dest)
            probe.assert_not_called()
        self.assertFalse(self.dest.exists())

    def test_stable_check(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.cli()
        self.assertIn('1 distribuciones verificadas', out.getvalue())
        self.assertFalse(self.dest.exists())

    def test_stable_stage_uses_private_copy(self):
        def consume(lot, stage, approval, dest, profile, **kwargs):
            self.assertNotEqual(stage, self.payload)
            self.assertEqual((stage / 'fixture').read_bytes(), self.data)
        with patch.object(op, 'provision', side_effect=consume) as consumer:
            self.cli(False)
            consumer.assert_called_once()
        self.assertFalse(self.dest.exists())


if __name__ == '__main__':
    unittest.main()

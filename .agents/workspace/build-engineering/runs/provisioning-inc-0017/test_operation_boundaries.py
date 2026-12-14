"""Contratos de autoridad sobre rutas efectivas, sin ejecutar herramientas."""
import contextlib
import io
import unittest
from unittest.mock import patch

import native_activation as activation
import offline_provision as op
from test_consumer_snapshot import ConsumerSnapshotTests


class OperationBoundaries(unittest.TestCase):
    def setUp(self):
        self.fixture = ConsumerSnapshotTests('test_stable_check')
        self.fixture.setUp()
        self.addCleanup(self.fixture.doCleanups)

    def test_check_only_does_not_grant_host_installation(self):
        f = self.fixture
        with patch.object(op, 'run') as run, \
                contextlib.redirect_stdout(io.StringIO()):
            f.cli()
            with self.assertRaisesRegex(ValueError, 'anfitriona'):
                f.cli(False)
            run.assert_not_called()
        self.assertFalse(f.dest.exists())

    def test_internal_license_not_activation(self):
        with patch.object(activation.subprocess, 'check_output') as probe:
            with self.assertRaisesRegex(ValueError, 'activación'):
                activation.exports(self.fixture.decision)
            probe.assert_not_called()

    def test_approval_bound_to_exact_lot_bytes(self):
        f = self.fixture
        f.decision['entries']['fixture']['sha256'] = '0' * 64
        with patch.object(op, 'provision') as consume:
            # Ejecutar la CLI con la adjudicación sintética alterada.
            import json
            f.approval.write_text(json.dumps(f.decision))
            with self.assertRaisesRegex(ValueError, 'Licencia'):
                f.cli(False)
            consume.assert_not_called()
        self.assertFalse(f.dest.exists())

    def test_stage_mutation_before_private_copy(self):
        f = self.fixture
        check = op.check_lot
        def mutate(*args, **kwargs):
            rows = check(*args, **kwargs)
            f.plan.write_bytes(f.plan.read_bytes() + b' ')
            return rows
        with patch.object(op, 'check_lot', side_effect=mutate), \
                patch.object(op.tempfile, 'TemporaryDirectory') as stage:
            f.check_rejected(False)
            stage.assert_not_called()

    def test_mutation_during_profile_probe_no_destination(self):
        f = self.fixture
        def mutate(*args):
            f.plan.write_bytes(f.plan.read_bytes() + b' ')
        with patch.object(op, 'check_host_approval', return_value={}), \
                patch.object(op, 'admit_profile', side_effect=mutate), \
                patch.object(op.os, 'uname', return_value=type('U', (), {
                    'sysname': 'Linux', 'machine': 'x86_64'})()), \
                patch.object(op.platform, 'libc_ver', return_value=('glibc', '2.41')), \
                patch.object(op, 'run') as run:
            with self.assertRaisesRegex(ValueError, 'Inventario modificado'):
                op.provision('plantuml', f.payload, f.decision, f.dest)
            run.assert_not_called()
        self.assertFalse(f.dest.exists())


if __name__ == '__main__':
    # Cargar exclusivamente los contratos nuevos de esta clase.
    result = unittest.TextTestRunner(verbosity=2).run(
        unittest.defaultTestLoader.loadTestsFromTestCase(OperationBoundaries))
    raise SystemExit(not result.wasSuccessful())

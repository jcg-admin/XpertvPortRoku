"""Contratos del control de autorización anfitriona, sin instalar."""
import unittest
from unittest.mock import patch

import offline_provision as op


class HostGateTests(unittest.TestCase):
    def setUp(self):
        self.snapshot = {
            'platform': 'linux-x86_64', 'os_id': 'debian',
            'os_version': '13', 'libc': ['glibc', '2.41'],
            'tools': {'node': {'path': '/fixture/node', 'sha256': 'a' * 64},
                      'npm': {'path': '/fixture/npm', 'sha256': 'b' * 64}},
        }
        self.record = {'disposition': 'approved_for_installation',
                       'abi_evidence_sha256': 'c' * 64,
                       'provenance_evidence_sha256': 'd' * 64,
                       'snapshot': self.snapshot}
        self.approval = {'hosts': {'brs': self.record}}

    def check(self, observed=None, approval=None):
        with patch.object(op, 'observe_host', create=True,
                          return_value=observed or self.snapshot):
            return op.check_host_approval('brs', approval or self.approval)

    def test_approved_matching_host(self):
        self.assertEqual(self.check(), self.snapshot)

    def test_missing_host_approval(self):
        with self.assertRaisesRegex(ValueError, 'anfitri'):
            self.check(approval={'hosts': {}})

    def test_pending_abi_disposition(self):
        self.record['disposition'] = 'pending'
        with self.assertRaisesRegex(ValueError, 'anfitri'):
            self.check()

    def test_missing_provenance_identity(self):
        del self.record['provenance_evidence_sha256']
        with self.assertRaisesRegex(ValueError, 'evidencia'):
            self.check()

    def test_incompatible_libc(self):
        observed = dict(self.snapshot, libc=['glibc', '2.40'])
        self.record['snapshot'] = observed
        with self.assertRaisesRegex(ValueError, 'Plataforma'):
            self.check(observed=observed)

    def test_changed_executable_rejected(self):
        changed = dict(self.snapshot, tools={
            **self.snapshot['tools'],
            'node': {'path': '/fixture/node', 'sha256': 'e' * 64}})
        with self.assertRaisesRegex(ValueError, 'Identidad'):
            self.check(observed=changed)

    def test_missing_executable_rejected(self):
        missing = dict(self.snapshot, tools={
            **self.snapshot['tools'], 'node': None})
        self.record['snapshot'] = missing
        with self.assertRaisesRegex(ValueError, 'anfitri'):
            self.check(observed=missing)

    def test_installation_gate_precedes_consumer(self):
        # El control se encuentra dentro de provision, no sólo en la CLI.
        with patch.object(op, 'check_host_approval', create=True,
                          side_effect=ValueError('anfitrión rechazado')) as gate:
            with self.assertRaisesRegex(ValueError, 'anfitrión rechazado'):
                op.provision('brs', None, {}, None)
            gate.assert_called_once_with('brs', {})

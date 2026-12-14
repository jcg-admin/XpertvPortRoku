"""Regresiones del oráculo de inc-0002; no ejecutan el puente real."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'inc-0002'))
from test_directed import RequestKey, SessionModel  # noqa: E402


class Findings(unittest.TestCase):
    def setUp(self):
        self.server = SessionModel()
        self.a = RequestKey('A', 'client', 'r1', 1)
        self.reordered = RequestKey('A', 'client', 'r1', 2)

    def test_f01_cancelled_identity_cannot_be_reused(self):
        self.server.cancel(self.a)
        self.assertFalse(self.server.accept(self.reordered, 's1'))
        self.assertEqual(self.server.active, {})

    def test_f01_accepted_identity_cannot_allocate_twice(self):
        self.assertTrue(self.server.accept(self.a, 's1'))
        self.assertFalse(self.server.accept(self.reordered, 's2'))
        self.assertEqual(self.server.active['A'], (self.a, 's1'))

    def test_f01_reordered_cancel_cannot_advance_fence(self):
        self.server.accept(self.a, 's1')
        self.server.cancel(RequestKey('A', 'client', 'r1', 99))
        self.assertTrue(self.server.accept(RequestKey('A', 'client', 'r2', 2), 's2'))
        self.assertEqual(self.server.active['A'][1], 's2')

    def test_f02_observe_cross_client_replacement(self):
        # Caracterización, NO aprobación de una política de propiedad.
        other = RequestKey('A', 'other', 'r2', 1)
        self.assertTrue(self.server.accept(self.a, 's1'))
        self.assertTrue(self.server.accept(other, 's2'))
        self.assertEqual(self.server.active['A'], (other, 's2'))
        self.assertEqual(set(self.server.high_water), {('A', 'client'), ('A', 'other')})


if __name__ == '__main__':
    unittest.main(verbosity=2)

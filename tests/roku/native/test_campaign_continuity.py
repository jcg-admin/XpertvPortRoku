"""Prueba que el avance no atraviesa muestras perdidas de Video."""

import unittest

from campaign import position_advances
from provenance import NativeError
from test_native import SimulatedClock


class CampaignContinuityTest(unittest.TestCase):
    def verify_advance(self, rows, first, last):
        clock = SimulatedClock()
        entries = iter(rows)

        def sample():
            delay, value = next(entries)
            clock.sleep(delay)
            if isinstance(value, str):
                raise NativeError(value)
            return {"state": "playing", "position_ms": value}

        observed = position_advances(sample, wait=clock.waiting, clock=clock)
        self.assertEqual((observed["first_ms"], observed["last"]["position_ms"]), (first, last))

    def test_continuous_short_advances_can_accumulate(self):
        self.verify_advance([(0, 100), (0, 300), (0, 650)], 100, 650)

    def test_temporary_failed_queries_cut_the_window(self):
        for issue in ("ecp_transport_unavailable", "ecp_http_502", "ecp_http_503"):
            with self.subTest(issue=issue):
                self.verify_advance([(0, 100), (0, issue), (0, 650), (0, 1200)], 650, 1200)

    def test_gap_past_the_observation_limit_cuts_the_window(self):
        self.verify_advance([(0, 100), (3.001, 650), (0, 1200)], 650, 1200)

    def test_exact_observation_limit_preserves_two_samples(self):
        self.verify_advance([(0, 100), (3, 650)], 100, 650)

    def test_position_regression_resets_even_above_first_position(self):
        self.verify_advance([(0, 100), (0, 450), (0, 350), (0, 650), (0, 900)], 350, 900)

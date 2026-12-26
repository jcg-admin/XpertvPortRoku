"""Ejercita exclusivamente respuestas de monitor sintéticas."""
import unittest

from lifecycle import summarize


def row(at, foreground, **fields):
    return dict(fields, elapsed_ms=at, foreground=foreground)


class LifecycleTests(unittest.TestCase):
    def test_tile_missing_but_slot_listed_and_ecp_reopens(self):
        result = summarize([row(0, "expected"), row(1000, "other", dev_slot="listed"),
                            row(2000, "expected")], home_ms=900, relaunch_ms=1800,
                           tile="not_visible", route="ecp")
        self.assertEqual(result["installed_slot_evidence_during_home"], "dev_slot_listed")
        self.assertEqual(result["home_tile_operator_observation"], "not_visible")
        self.assertEqual(result["relaunch_operator_route"], "ecp")
        self.assertEqual(result["relaunch_foreground_evidence"], "expected_foreground_after_action")

    def test_either_endpoint_403_is_unknown_independently(self):
        result = summarize([row(800, "expected", dev_slot="listed"),
                            row(1500, "other", dev_slot="unavailable", slot_issue="ecp_http_403")],
                           home_ms=1000)
        self.assertEqual(result["installed_slot_evidence_during_home"], "unknown")
        self.assertEqual(result["foreground_after_home"], "other_foreground")
        result = summarize([row(1600, "unavailable", dev_slot="listed",
                                foreground_issue="ecp_http_403")], home_ms=1000)
        self.assertEqual(result["installed_slot_evidence_during_home"], "dev_slot_listed")
        self.assertEqual(result["foreground_after_home"], "unknown")

    def test_not_listed_does_not_mean_uninstalled(self):
        result = summarize([row(1000, "other", dev_slot="not_listed")], home_ms=900)
        self.assertEqual(result["installed_slot_evidence_during_home"], "dev_slot_not_listed")
        self.assertFalse(result["uninstall_inferred"])
        self.assertEqual(result["home_tile_operator_observation"], "unknown")

    def test_weak_relaunch_trace_stays_unknown(self):
        for samples, route in (
            ([row(0, "expected"), row(1000, "other"), row(1900, "different_version")], "ecp"),
            ([row(0, "expected"), row(1000, "other"), row(1900, "expected")], "unknown"),
            ([row(0, "expected"), row(1000, "unavailable"), row(1900, "expected")], "home_tile"),
        ):
            result = summarize(samples, home_ms=900, relaunch_ms=1800, route=route)
            self.assertEqual(result["relaunch_foreground_evidence"], "unknown")

    def test_bad_clock_and_contradictory_operator_input(self):
        with self.assertRaisesRegex(ValueError, "invalid_lifecycle_samples"):
            summarize([row(1000, "other"), row(500, "expected")], home_ms=900)
        with self.assertRaisesRegex(ValueError, "invalid_lifecycle_direct_observation"):
            summarize([], home_ms=900, relaunch_ms=1800, tile="not_visible", route="home_tile")

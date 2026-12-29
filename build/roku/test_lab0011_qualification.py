"""Comprueba que las recetas rechacen una reproducción RED falsificada."""

import json
import unittest

from lab0011_qualification import (
    PAYLOAD_LABELS, SELECTION_LABELS, RED_FAILURES, RED_SELECTION_FAILURES,
    validate_subtitle_payload, validate_subtitle_selection,
)


def outcome(label, status):
    return f"{status} {json.dumps({'label': label})}\n".encode()


def report(labels, failures=()):
    raw = b"".join(outcome(label, "FAIL" if label in failures else "PASS") for label in labels)
    return raw + f"FAILURES= {len(failures)}\n".encode()


class SubtitlePayloadQualificationTests(unittest.TestCase):
    def setUp(self):
        self.red = report(PAYLOAD_LABELS, RED_FAILURES)
        self.green = report(PAYLOAD_LABELS)

    def test_exact_named_red_failures_and_green_counts(self):
        validate_subtitle_payload(self.red, "red")
        validate_subtitle_payload(self.green, "green")
        validate_subtitle_selection(report(SELECTION_LABELS, RED_SELECTION_FAILURES), "red")
        validate_subtitle_selection(report(SELECTION_LABELS), "green")

    def test_red_does_not_accept_substituted_failure_or_missing_case(self):
        for raw in (self.red.replace(RED_FAILURES[0].encode(), b"unrelated"),
                    self.red + outcome("extra", "PASS"),
                    self.green, self.red.replace(b"FAILURES= 6", b"FAILURES= 0")):
            with self.subTest(raw=raw), self.assertRaises(ValueError):
                validate_subtitle_payload(raw, "red")

    def test_green_refuses_red_or_zero_assertions(self):
        for raw in (self.red, b"FAILURES= 0\n", self.green + b"FAILURES= 0\n",
                    report(PAYLOAD_LABELS[::-1]), report(PAYLOAD_LABELS[:-1] + PAYLOAD_LABELS[:1])):
            with self.subTest(raw=raw), self.assertRaises(ValueError):
                validate_subtitle_payload(raw, "green")

    def test_selection_refuses_substituted_success_label(self):
        renamed = SELECTION_LABELS[:-1] + ("different",)
        with self.assertRaises(ValueError):
            validate_subtitle_selection(report(renamed), "green")

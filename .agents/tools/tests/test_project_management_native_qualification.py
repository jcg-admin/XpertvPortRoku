"""Prueba que evidencia nativa incompleta no se promueva a PASS."""
from copy import deepcopy
import unittest

from project_management_native_qualification import validate_exit, verify_case_lines


class NativeEvidenceTest(unittest.TestCase):
    def test_exact_captured_exit_is_required(self):
        capture = {"exit_code": 0, "exited": True, "capture_complete": True, "timed_out": False,
                   "capture_error": None, "termination_error": None}
        result = {"execution_exit": 0, "verification_exit": 0, "timed_out": False,
                  "termination_error": None, "capture_method": "System.Diagnostics.Process",
                  "execution_capture": capture, "validator_capture": dict(capture)}
        validate_exit(b"0\r\n", b"", result)
        for field, value in (("exit_code", None), ("capture_complete", False), ("timed_out", True),
                             ("termination_error", "still running"), ("exit_code", 7)):
            with self.subTest(field=field, value=value):
                altered = deepcopy(result)
                altered["execution_capture"][field] = value
                with self.assertRaisesRegex(ValueError, "capture"):
                    validate_exit(b"0\r\n", b"", altered)
        with self.assertRaises(ValueError):
            validate_exit(b"", b"", result)

    def test_exact_case_order_and_single_population(self):
        names = [f"Bridge synthetic {i}" for i in range(120)]
        report = [f"PASS {name}" for name in names]
        captured = "\n".join(report).encode()
        validated = (captured + b"\nEXPECTED=120 OBSERVED=120 FAIL=0 NOT_RUN=0 MISSING=0\n")
        self.assertEqual(len(verify_case_lines(captured, validated, names)), 120)
        for bad in (report[:-1], report[:-1] + [report[0]], list(reversed(report)),
                    report[:-1] + ["NOT_RUN " + names[-1]]):
            with self.assertRaises(ValueError):
                verify_case_lines("\n".join(bad).encode(), validated, names)

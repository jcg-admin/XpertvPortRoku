"""Prueba marcas causales y límites sin red ni dispositivo."""
import importlib.util
from pathlib import Path
import unittest

from telemetry import parse_line

module_path = Path(__file__).with_name("live_causes") / "stage.py"
spec = importlib.util.spec_from_file_location("live_causes_stage", module_path)
stage = importlib.util.module_from_spec(spec)
spec.loader.exec_module(stage)


class LiveCausesTests(unittest.TestCase):
    def test_scope_and_no_private_properties(self):
        self.assertEqual(
            parse_line('XPR_NATIVE_CAUSE {"phase":"play_proxy_error_direct","generation":7,'
                       '"attempt":5,"origin":"private","headers":{"secret":"private"}}'),
            {"kind": "live_cause", "phase": "play_proxy_error_direct", "generation": 7, "attempt": 5},
        )
        for payload in ('{"phase":"https://private.invalid","generation":7,"attempt":0}',
                        '{"phase":"fire_startup","generation":true,"attempt":0}',
                        '{"phase":"fire_startup","generation":1,"attempt":-1}'):
            self.assertIsNone(parse_line("XPR_NATIVE_CAUSE " + payload))

    def test_marker_only_changes_named_routine_before_actuation(self):
        original = b"sub A()\n    play\nend sub\nsub B()\n    play\nend sub\n"
        result = stage.insert_marker(original, "B", "    play", "    mark")
        self.assertEqual(result, b"sub A()\n    play\nend sub\nsub B()\n    mark\n    play\nend sub\n")

    def test_anchor_changes_fail_closed(self):
        with self.assertRaises(ValueError):
            stage.insert_marker(b"sub A()\n    play\n    play\nend sub\n", "A", "    play", "    mark")


if __name__ == "__main__":
    unittest.main()

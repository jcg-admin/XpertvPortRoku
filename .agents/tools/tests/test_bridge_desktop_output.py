"""Valida que el flujo activo Desktop sólo requiera el Bridge."""

from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import Mock

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import desktop_check


class BridgeDesktopOutputTest(unittest.TestCase):
    def test_verifies_bridge_without_reading_installer_or_roku_package(self):
        backend = Mock()
        backend.check_bridge.return_value = {"format": "fixture"}
        with TemporaryDirectory() as folder:
            file = Path(folder).resolve() / "Bridge.fixture"
            file.write_bytes(b"synthetic")
            result = desktop_check.verify_bridge(file, backend=backend)
        backend.check_bridge.assert_called_once_with(b"synthetic")
        backend.approved_resource.assert_not_called()
        backend.validate_input.assert_not_called()
        self.assertEqual(result, {"bridge": {"format": "fixture"},
                                  "executed": False, "package_generated": False})

    def test_missing_output_is_rejected_before_backend(self):
        with TemporaryDirectory() as folder:
            backend = Mock()
            with self.assertRaises((ValueError, OSError)):
                desktop_check.verify_bridge(Path(folder) / "absent.fixture", backend=backend)
            backend.check_bridge.assert_not_called()

    def test_native_parser_rejects_non_pe_without_legacy_build_driver(self):
        self.assertTrue(callable(desktop_check.backend_contract().check_bridge))
        with TemporaryDirectory() as folder:
            file = Path(folder).resolve() / "not-a-pe.fixture"
            file.write_bytes(b"unrecognized container")
            with self.assertRaisesRegex(ValueError, "PE/CLR"):
                desktop_check.verify_bridge(file)

    def test_active_dispatch_does_not_schedule_installer(self):
        source = (TOOLS / "verify.py").read_text()
        self.assertIn("test_bridge_desktop_product_identity.py", source)
        self.assertIn('run("loopback"', source)
        self.assertNotIn('"device_order"', source)
        self.assertNotIn("test_desktop_owned_product_identity.py", source)

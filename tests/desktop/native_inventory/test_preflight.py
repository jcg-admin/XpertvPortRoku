"""Comprueba el rechazo del catálogo antes de verificar resultados sintéticos."""
import contextlib
import io
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import Mock, patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import verify_native_inventory as inventory


class NativeInventoryTests(unittest.TestCase):
    def test_blank_catalog_row_does_not_start_validation(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "result"
            args = ["inventory", "dotnet", "fixture.exe", str(root)]
            with patch.object(sys, "argv", args), patch.object(
                inventory.subprocess, "check_output", return_value=b"Case One\n \t\n"
            ), patch.object(inventory.subprocess, "run", return_value=Mock(returncode=3)) as validate:
                with self.assertRaisesRegex(ValueError, "Empty or duplicate native inventory"):
                    inventory.main()
                validate.assert_not_called()
            self.assertFalse((root / "expected-cases.txt").exists())

    def test_nonempty_catalog_reaches_all_synthetic_validations(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "result"
            args = ["inventory", "dotnet", "fixture.exe", str(root)]
            exits = [0, 3, 3, 3, 3, 3, 1, 2, 3, 3, 3, 3]
            mock_returns = [Mock(returncode=code, stdout=b"", stderr=b"") for code in exits]
            with patch.object(sys, "argv", args), patch.object(
                inventory.subprocess, "check_output", return_value=b"Case One\n"
            ), patch.object(inventory.subprocess, "run", side_effect=mock_returns) as validate:
                with contextlib.redirect_stdout(io.StringIO()):
                    inventory.main()
                self.assertEqual(validate.call_count, len(exits))
            self.assertEqual((root / "expected-cases.txt").read_bytes(), b"Case One\n")

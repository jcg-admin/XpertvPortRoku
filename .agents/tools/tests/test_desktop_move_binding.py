"""Comprueba que las rutas nuevas no alteran la evidencia de Windows 0007."""

from pathlib import Path
import tempfile
import unittest

from project_management_native_qualification import historical_compiler_input
from project_management_source_paths import HISTORICAL_APP, current_path


class DesktopMoveBindingTest(unittest.TestCase):
    def test_current_receipt_resolves_a_byte_identical_relocated_source(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "xupertv-roku").mkdir()
            target = root / "xupertv-desktop/bridge/XuperTvBridge.cs"
            target.parent.mkdir(parents=True)
            target.write_bytes(b"unchanged declarations")
            old = f"{HISTORICAL_APP}/installer/XuperTvBridge.cs"
            self.assertEqual(current_path(root, old), target)
            self.assertEqual(current_path(root, old).read_bytes(), b"unchanged declarations")
            duplicate = root / "xupertv-roku/installer/XuperTvBridge.cs"
            duplicate.parent.mkdir(parents=True)
            duplicate.write_bytes(b"unchanged declarations")
            with self.assertRaisesRegex(ValueError, "exactly one bridge"):
                current_path(root, old)

    def test_project_projection_only_restores_desktop_source_links(self):
        old = (
            f'<Compile Include="../../{HISTORICAL_APP}/installer/XuperTvBridge.cs" Link="b" />\n'
            f'<Compile Include="../../{HISTORICAL_APP}/installer/XuperTvInstaller.cs" Link="i" />\n'
        ).encode()
        new = (
            b'<Compile Include="../../xupertv-desktop/bridge/XuperTvBridge.cs" Link="b" />\n'
            b'<Compile Include="../../xupertv-desktop/installer/XuperTvInstaller.cs" Link="i" />\n'
        )
        self.assertEqual(historical_compiler_input("tests/desktop/DesktopCharacterization.csproj", new), old)
        changed = new.replace(b'Link="b"', b'Link="different"')
        self.assertNotEqual(historical_compiler_input("tests/desktop/DesktopCharacterization.csproj", changed), old)
        self.assertEqual(historical_compiler_input("tests/desktop/CaseRunner.cs", new), new)

"""Comprueba el consumidor activo sin iniciar Bridge ni Installer."""

import importlib.util
from pathlib import Path
import runpy
import shutil
import sys
import tempfile
import unittest
from unittest.mock import patch

TOOLS = Path(__file__).resolve().parents[1]
LEGACY_BRIDGE = Path("xupertv-roku/installer/XuperTvBridge.cs")
CURRENT_BRIDGE = Path("desktop/bridge/XuperTvBridge.cs")
CURRENT_INSTALLER = Path("desktop/installer/XuperTvInstaller.cs")


class DesktopSourceLayoutTests(unittest.TestCase):
    def setUp(self):
        sandbox = tempfile.TemporaryDirectory()
        self.addCleanup(sandbox.cleanup)
        self.root = Path(sandbox.name).resolve()

    def create(self, path):
        target = self.root / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(b"fixture\n")
        return target

    def bridge_from_active_runner(self):
        tools = self.root / ".agents/tools"
        tools.mkdir(parents=True)
        runner = tools / "loopback.py"
        shutil.copyfile(TOOLS / runner.name, runner)
        resolver = TOOLS / "desktop_source_layout.py"
        if resolver.is_file():
            shutil.copyfile(resolver, tools / resolver.name)
        with patch.object(sys, "path", [str(tools), *sys.path]):
            return runpy.run_path(str(runner))["SOURCE"]

    def test_legacy_bridge(self):
        expected = self.create(LEGACY_BRIDGE)
        self.assertEqual(self.bridge_from_active_runner(), expected)

    def test_standalone_bridge(self):
        expected = self.create(CURRENT_BRIDGE)
        self.assertEqual(self.bridge_from_active_runner(), expected)

    def test_ambiguous_bridge_rejected(self):
        self.create(LEGACY_BRIDGE)
        self.create(CURRENT_BRIDGE)
        with self.assertRaisesRegex(ValueError, "exactly one"):
            self.bridge_from_active_runner()

    def test_canonical_bridge_root(self):
        expected = self.create(Path("xupertv-desktop/bridge/XuperTvBridge.cs"))
        self.assertEqual(self.bridge_from_active_runner(), expected)

    def test_concurrent_old_and_canonical_roots_rejected(self):
        self.create(Path("desktop/bridge/XuperTvBridge.cs"))
        self.create(Path("xupertv-desktop/bridge/XuperTvBridge.cs"))
        with self.assertRaisesRegex(ValueError, "exactly one bridge"):
            self.bridge_from_active_runner()

    def test_copy_does_not_qualify_as_bridge(self):
        self.create(CURRENT_BRIDGE.with_stem("XuperTvBridge-copy"))
        with self.assertRaisesRegex(ValueError, "exactly one"):
            self.bridge_from_active_runner()

    def test_installer_locator_is_component_specific(self):
        expected = self.create(CURRENT_INSTALLER)
        self.create(CURRENT_BRIDGE)
        spec = importlib.util.spec_from_file_location(
            "xpr_layout", TOOLS / "desktop_source_layout.py"
        )
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        self.assertEqual(module.desktop_source_path(self.root, "installer"), expected)
        with self.assertRaisesRegex(ValueError, "Unknown Desktop component"):
            module.desktop_source_path(self.root, "../bridge")

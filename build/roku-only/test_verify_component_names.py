"""Pruebas de nombres y URI sobre inventarios portables de producto."""
from pathlib import Path, PureWindowsPath
from unittest import TestCase
from unittest.mock import patch

import verify_component_names as component


class VerifyComponentNamesTest(TestCase):
    def verify(self, files, *, windows_paths=False):
        with patch.object(component, "load_tree", return_value=files):
            if windows_paths:
                with patch.object(component, "Path", PureWindowsPath):
                    return component.verify(Path("."))
            return component.verify(Path("."))

    def test_missing_sibling_is_caught_on_windows(self):
        files = {
            "components/SamplePanel.xml": (
                b'<component name="SamplePanel" extends="Group">'
                b'<script uri="pkg:/source/Shared.brs"/></component>'
            ),
            "components/SamplePanel.brs": b"sub Init()\nend sub",
            "source/Shared.brs": b"",
        }
        for windows in (False, True):
            with self.subTest(windows=windows), self.assertRaisesRegex(ValueError, "Missing sibling"):
                self.verify(files, windows_paths=windows)

    def test_rejects_misnamed_brighterscript(self):
        with self.assertRaisesRegex(ValueError, "PascalCase"):
            self.verify({"source/test_double.bs": b""})

    def test_rejects_misnamed_xml_only_component(self):
        with self.assertRaisesRegex(ValueError, "component type"):
            self.verify({"components/sample_panel.xml": b'<component name="sample_panel" extends="Group"/>'})

    def test_rejects_mis_cased_local_xml_type(self):
        files = {
            "components/SamplePanel.xml": b'<component name="SamplePanel" extends="Group"/>',
            "components/HostView.xml": (
                b'<component name="HostView" extends="Group"><children><samplePanel/></children></component>'
            ),
        }
        with self.assertRaisesRegex(ValueError, "mis-cased SceneGraph type"):
            self.verify(files)

    def test_rejects_wrong_case_import_in_brighterscript(self):
        files = {
            "source/Entry.bs": b'import "pkg:/source/shared.bs"\n',
            "source/Shared.bs": b"",
        }
        with self.assertRaisesRegex(ValueError, "missing_pkg_reference"):
            self.verify(files)

    def test_allows_exact_xml_and_brighterscript_pair(self):
        files = {
            "components/OwnerDialog.xml": (
                b'<component name="OwnerDialog" extends="Group">'
                b'<script uri="pkg:/components/OwnerDialog.bs"/></component>'
            ),
            "components/OwnerDialog.bs": b'import "pkg:/source/Shared.bs"\n',
            "source/Shared.bs": b"",
        }
        self.assertEqual(self.verify(files, windows_paths=True), 1)

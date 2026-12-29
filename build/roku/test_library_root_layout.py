"""Caracteriza el árbol declarativo temporal de la escena y de la biblioteca."""

from pathlib import Path
import unittest
import xml.etree.ElementTree as ET


class LibraryRootLayoutTest(unittest.TestCase):
    def test_library_group_shares_ui_layout_and_scripts_with_legacy_scene(self):
        components = Path(__file__).resolve().parents[2] / "xupertv-lib/src/components"
        scene = ET.parse(components / "MainScene.xml").getroot()
        library = ET.parse(components / "LibraryRoot.xml").getroot()
        self.assertEqual(scene.attrib, {"name": "MainScene", "extends": "Scene"})
        self.assertEqual(library.attrib, {"name": "LibraryRoot", "extends": "Group"})
        for path in ("./children", "./script"):
            self.assertEqual([ET.tostring(node) for node in library.findall(path)],
                             [ET.tostring(node) for node in scene.findall(path)])
        signals = scene.findall("./interface/field")
        fields = library.findall("./interface/field")
        self.assertEqual(fields[0].attrib, {
            "id": "deferLibraryActivation", "type": "boolean", "value": "true",
        })
        self.assertEqual([node.attrib for node in signals[1:]], [node.attrib for node in fields[3:]])
        self.assertEqual(fields[1].attrib, {
            "id": "libraryStartRequested", "type": "boolean", "value": "false",
            "onChange": "OnLibraryStartRequested",
        })
        self.assertEqual(fields[2].attrib, {
            "id": "libraryActivationStatus", "type": "string", "value": "idle",
        })
        self.assertEqual(library.findall("./interface/function"), [])

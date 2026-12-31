"""Caracteriza el árbol declarativo temporal de la escena y de la biblioteca."""

from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
import xml.etree.ElementTree as ET

from prepare_sources import SCENE_XML_ALIASES, SCENE_SCRIPT_ALIASES, scene_member


def scene_layout_path(source):
    """Usa el mismo contrato de ubicación que la composición exacta."""
    members = {path.relative_to(source).as_posix()
               for path in (source / "components").rglob("*") if path.is_file()}
    scene = scene_member(members)
    lifecycle = scene_member(members, SCENE_SCRIPT_ALIASES)
    if lifecycle != scene.removesuffix(".xml") + ".brs":
        raise ValueError("MainScene layout and lifecycle use different locations")
    return source / scene


class LibraryRootLayoutTest(unittest.TestCase):
    def test_library_group_shares_ui_layout_and_scripts_with_legacy_scene(self):
        source = Path(__file__).resolve().parents[2] / "xupertv-lib/src"
        scene = ET.parse(scene_layout_path(source)).getroot()
        library = ET.parse(source / "components/LibraryRoot.xml").getroot()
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

    def test_scene_locator_accepts_each_complete_layout(self):
        for xml, script in zip(SCENE_XML_ALIASES, SCENE_SCRIPT_ALIASES):
            with self.subTest(xml=xml), TemporaryDirectory(prefix="scene location ") as directory:
                source = Path(directory)
                self.write_members(source, (xml, script))
                self.assertEqual(scene_layout_path(source), source / xml)

    def test_scene_locator_rejects_duplicate_missing_or_mixed_layouts(self):
        old_xml, current_xml = SCENE_XML_ALIASES
        old_script, current_script = SCENE_SCRIPT_ALIASES
        for members, diagnostic in (
            ((old_xml, current_xml, current_script), "Ambiguous MainScene"),
            ((current_xml, old_script, current_script), "Ambiguous MainScene"),
            ((current_script,), "Missing MainScene"),
            ((current_xml,), "Missing MainScene"),
            ((current_xml, old_script), "different locations"),
            ((current_xml.replace("MainScene.xml", "mainscene.xml"), current_script),
             "Incorrectly cased MainScene"),
        ):
            with self.subTest(members=members), TemporaryDirectory() as directory:
                source = Path(directory)
                self.write_members(source, members)
                with self.assertRaisesRegex(ValueError, diagnostic):
                    scene_layout_path(source)

    @staticmethod
    def write_members(source, members):
        for name in members:
            member = source / name
            member.parent.mkdir(parents=True, exist_ok=True)
            member.write_text("fixture", encoding="utf-8")

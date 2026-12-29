"""Prueba locadores del replay sin abrir red ni ejecutar un paquete."""

from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from replay_bridge_wire import bridge_scripts, replay_channel
from roku.source_locator import BRIDGE_XML


class BridgeWireSourceLayoutTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)

    def make_channel(self, location, descriptor):
        channel = self.root / location
        (channel / "source").mkdir(parents=True)
        (channel / "manifest").touch()
        xml = channel / descriptor
        xml.parent.mkdir(parents=True)
        script = xml.with_suffix(".brs")
        script.touch()
        xml.write_text(f'<script uri="pkg:/{script.relative_to(channel).as_posix()}" />',
                       encoding="utf-8")
        return channel, script

    def test_retains_historical_mono_and_declared_script_path(self):
        channel, script = self.make_channel("xupertv-roku", "components/Tasks/BridgeTask.xml")
        self.assertEqual(replay_channel(self.root, None), channel)
        self.assertEqual(bridge_scripts(channel), (script,))

    def test_split_repo_requires_explicit_stage_and_uses_owned_xml(self):
        (self.root / "xupertv-app/src").mkdir(parents=True)
        (self.root / "xupertv-lib/src").mkdir(parents=True)
        stage, script = self.make_channel("staged", BRIDGE_XML)
        with self.assertRaisesRegex(ValueError, "--source"):
            replay_channel(self.root, None)
        self.assertEqual(replay_channel(self.root, stage), stage)
        self.assertEqual(bridge_scripts(stage), (script,))
        duplicate = stage / "components/bridge/BridgeTask.xml"
        duplicate.parent.mkdir()
        duplicate.touch()
        with self.assertRaisesRegex(ValueError, "ambiguous"):
            bridge_scripts(stage)


if __name__ == "__main__":
    unittest.main()

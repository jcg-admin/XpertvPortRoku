"""Control de composición propia, sin activación ni servicios de red."""

import re
import unittest
from pathlib import Path


class OwnSceneStartupTest(unittest.TestCase):
    def test_startup_has_no_update_task_or_entry_point(self):
        root = Path(__file__).resolve().parents[2]
        scene = (root / "xupertv-roku/components/MainScene.brs").read_text(encoding="utf-8")
        xml = (root / "xupertv-roku/components/MainScene.xml").read_text(encoding="utf-8")
        self.assertIsNone(re.search(r'(?m)\b(?:CheckOtaKit|OtaKitTask)\b', scene))
        self.assertNotIn('id="otaInfo"', xml)

    def test_production_tree_has_no_ota_task_or_consumer(self):
        root = Path(__file__).resolve().parents[2] / "xupertv-roku"
        artifacts = sorted(p.relative_to(root).as_posix() for p in root.rglob("OtaKitTask.*"))
        consumers = sorted(
            p.relative_to(root).as_posix() for p in root.rglob("*")
            if p.is_file() and p.suffix in {".brs", ".xml"} and (
                re.search(rb"\b(?:OtaKitTask|CheckOtaKit|OnOtaDone|otaInfo)\b", p.read_bytes())
            )
        )
        self.assertEqual((artifacts, consumers), ([], []))


if __name__ == "__main__":
    unittest.main()

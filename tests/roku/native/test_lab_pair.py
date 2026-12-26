"""Prueba controles que detectan mutaciones del par LAB C06."""
from io import BytesIO
import unittest
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from evaluate_live_profile import PLAYER, engineering_manifest, overlay
from provenance import NativeError
from verify_lab_pair import verify_delta, verify_lab_layout


class PairTests(unittest.TestCase):
    def setUp(self):
        self.observer = b"sub XprAttachLiveProbe()\nend sub\n"
        self.original = {
            "manifest": b"title=Roku\nsubtitle=Product\nbuild_version=54\n",
            PLAYER: (b'    m.video.ObserveField("position", "OnPosition")\n'
                     b'    m.video.control = "play"\n'),
            "source/main.brs": b"sub main()\nend sub\n",
        }
        self.lab = dict(self.original)
        self.lab["manifest"] = engineering_manifest(self.original["manifest"])
        self.lab[PLAYER] = overlay(self.original[PLAYER], self.observer)

    def test_exact_two_members(self):
        self.assertEqual(verify_delta(self.original, self.lab, self.observer), [PLAYER, "manifest"])

    def test_member_addition_and_deletion(self):
        for mutated in (dict(self.lab, unexpected=b"yes"),
                        {k: v for k, v in self.lab.items() if k != "source/main.brs"}):
            with self.assertRaisesRegex(NativeError, "lab_pair_inventory_mismatch"):
                verify_delta(self.original, mutated, self.observer)

    def test_third_member_and_omitted_overlay(self):
        for mutated in (dict(self.lab, **{"source/main.brs": b"changed"}),
                        dict(self.lab, **{PLAYER: self.original[PLAYER]})):
            with self.assertRaisesRegex(NativeError, "lab_pair_delta_mismatch"):
                verify_delta(self.original, mutated, self.observer)

    def test_alt_player_manifest_and_observer(self):
        for mutated, probe in ((dict(self.lab, **{PLAYER: b"changed"}), self.observer),
                               (dict(self.lab, manifest=b"build_version=154"), self.observer),
                               (self.lab, b"unexpected observer")):
            with self.assertRaisesRegex(NativeError, "lab_pair_overlay_mismatch"):
                verify_delta(self.original, mutated, probe)

    def test_zip_layout_rejects_order_case_and_time(self):
        for names, time, error in (
            (["a", "b"], (1980, 1, 1, 0, 0, 0), None),
            (["b", "a"], (1980, 1, 1, 0, 0, 0), "order"),
            (["A", "a"], (1980, 1, 1, 0, 0, 0), "order"),
            (["a", "b"], (1980, 1, 2, 0, 0, 0), "metadata"),
        ):
            wire = BytesIO()
            with ZipFile(wire, "w") as book:
                for name in names:
                    entry = ZipInfo(name, time)
                    entry.create_system = 3
                    entry.external_attr = 0o100644 << 16
                    book.writestr(entry, b"x", compress_type=ZIP_DEFLATED)
            with ZipFile(wire) as book:
                if error:
                    with self.assertRaisesRegex(NativeError, f"lab_pair_archive_{error}_mismatch"):
                        verify_lab_layout(book)
                else:
                    verify_lab_layout(book)


if __name__ == "__main__":
    unittest.main()

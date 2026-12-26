"""Verifica el delta productivo y los rechazos de contaminación LAB."""
import unittest

from provenance import NativeError
from verify_product_pair import ENTRY_COUNT, EXPECTED_DELTA, SETTINGS, validate_payload


class ProductPairTests(unittest.TestCase):
    def setUp(self):
        self.old = dict.fromkeys(EXPECTED_DELTA, b"before")
        self.old.update({f"images/art-{i}.png": b"same" for i in range(ENTRY_COUNT - len(EXPECTED_DELTA))})
        self.old["manifest"] = b"title=XuperTV\nsubtitle=Candidato Roku-only 0003 (...)\nbuild_version=54\n"
        self.old[SETTINGS] = b'<Label text="Candidato Roku-only 0003 fixture"/>'
        self.new = dict(self.old)
        self.new.update(dict.fromkeys(EXPECTED_DELTA, b"after"))
        self.new["manifest"] = self.old["manifest"].replace(b"0003", b"0005").replace(b"54", b"55")
        self.new[SETTINGS] = self.old[SETTINGS].replace(b"0003", b"0005")

    def test_exact_delta(self):
        self.assertEqual(validate_payload(self.old, self.new), sorted(EXPECTED_DELTA))

    def test_missing_and_new_member(self):
        self.new.pop("images/art-0.png")
        self.new["installer/bridge.cs"] = b"forbidden"
        with self.assertRaisesRegex(NativeError, "product_pair_inventory_mismatch"):
            validate_payload(self.old, self.new)

    def test_extra_changed_member(self):
        self.new["images/art-0.png"] = b"changed"
        with self.assertRaisesRegex(NativeError, "product_pair_delta_mismatch"):
            validate_payload(self.old, self.new)

    def test_changed_auxiliary_manifest_property(self):
        self.new["manifest"] = self.new["manifest"].replace(b"XuperTV", b"Unrelated")
        with self.assertRaisesRegex(NativeError, "product_pair_visible_identity_mismatch"):
            validate_payload(self.old, self.new)

    def test_lab_markers(self):
        for token in (b"xpr_native_live", b"XPR_NATIVE_CAUSE", b"XprLiveTick", b"LAB C06"):
            with self.subTest(token=token):
                self.new["components/5ac93.brs"] = b"print " + token
                with self.assertRaisesRegex(NativeError, "product_pair_engineering_marker"):
                    validate_payload(self.old, self.new)

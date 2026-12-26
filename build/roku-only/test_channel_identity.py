"""Casos fuente sintéticos de normalización de identidad."""
import unittest

from verify_channel_identity import verify_manifest, verify_settings, verify_version_hook

TECH = "major_version=2\nminor_version=0\nbuild_version=49\nbs_const=CONST_DEBUG=false\nui_resolutions=fhd\n"
BEFORE = "title=XuperTV\nsubtitle=Edición Manguangua\n" + TECH
AFTER = "title=XuperTV\n" + TECH


class ChannelIdentityTests(unittest.TestCase):
    def test_public_brand_changes_only(self):
        self.assertEqual(verify_manifest(BEFORE, AFTER), "2.0.49")

    def test_such_build_or_flags_changes_fail(self):
        for wrong in (AFTER.replace("49", "50"), AFTER.replace("false", "true"),
                      AFTER.replace("fhd", "hd")):
            with self.assertRaisesRegex(ValueError, "technical_identity_changed"):
                verify_manifest(BEFORE, wrong)

    def test_explicit_version_pin_never_waives_other_identity_fields(self):
        normalized = AFTER.replace("49", "56")
        self.assertEqual(verify_manifest(BEFORE, normalized, expected_version="2.0.56"), "2.0.56")
        with self.assertRaisesRegex(ValueError, "technical_identity_changed"):
            verify_manifest(BEFORE, normalized.replace("false", "true"), expected_version="2.0.56")

    def test_duplicate_field_or_old_brand_fail(self):
        with self.assertRaisesRegex(ValueError, "duplicate"):
            verify_manifest(BEFORE, AFTER + "build_version=49\n")
        with self.assertRaisesRegex(ValueError, "invalid_public_brand"):
            verify_manifest(BEFORE, BEFORE)

    def test_single_settings_label_without_fixed_version(self):
        verify_settings('<component><Label id="appVersion" text=""/></component>', "appVersion")
        for xml, reason in (
            ('<component><Label id="appVersion" text="2.0.56"/></component>', "static_version_label"),
            ('<component><Label id="appVersion"/><Label id="appVersion"/></component>', "ambiguous_version_label"),
            ('<component><Label id="appVersion" text="Manguangua"/></component>', "legacy_settings_label"),
        ):
            with self.assertRaisesRegex(ValueError, reason):
                verify_settings(xml, "appVersion")

    def test_getversion_and_node_integration_anchors(self):
        code = 'app = CreateObject("roAppInfo")\nm.node = m.top.FindNode("appVersion")\nm.node.text = app.GetVersion()'
        verify_version_hook(code, "appVersion")
        with self.assertRaisesRegex(ValueError, "missing_roappinfo_version_hook"):
            verify_version_hook(code.replace(".GetVersion()", ".GetValue()"), "appVersion")
        with self.assertRaisesRegex(ValueError, "version_hook_not_wired_to_label"):
            verify_version_hook(code, "different")

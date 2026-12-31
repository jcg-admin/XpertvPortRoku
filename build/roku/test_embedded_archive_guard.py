"""Ejercita límites del perfil embebido con ZIP mínimos sólo en memoria."""

from copy import deepcopy
from hashlib import sha256
from io import BytesIO
import unittest
from unittest.mock import patch
from warnings import catch_warnings, simplefilter
from zipfile import ZipFile

from embedded_archive_guard import inspect_embedded_archives, inspect_inner_library


SLOT = "lib/xupertv-lib.zip"
MANIFEST = b"title=Fixture\nmajor_version=2\nminor_version=0\nbuild_version=57\n"
LIBRARY_MANIFEST = MANIFEST + b"rsg_version=1.3\nsg_component_libs_provided=XuperTVLib\n"
ROOT_XML = b'<component name="LibraryRoot" extends="Group"/>'


def fixture_zip(entries):
    stream = BytesIO()
    with catch_warnings():
        simplefilter("ignore", UserWarning)
        with ZipFile(stream, "w") as archive:
            for name, data in entries:
                archive.writestr(name, data)
    return stream.getvalue()


def fixture_inventory(entries):
    return {name: {"bytes": len(data), "sha256": sha256(data).hexdigest()} for name, data in entries}


class EmbeddedArchiveGuardTest(unittest.TestCase):
    def setUp(self):
        self.revision = "1" * 40
        self.version = "2.0.57"
        self.inner_entries = [("manifest", LIBRARY_MANIFEST),
                              ("components/LibraryRoot.xml", ROOT_XML),
                              ("components/MainScene.brs", b"fixture shared lifecycle")]
        self.library = fixture_zip(self.inner_entries)
        self.expected = sha256(self.library).hexdigest()
        self.outer_entries = [
            ("manifest", MANIFEST),
            ("source/Main.brs", b'scene = screen.CreateScene("BootstrapScene")\n'),
            ("components/BootstrapScene/BootstrapScene.xml", b"fixture"),
            ("components/BootstrapScene/BootstrapScene.brs", b"fixture"),
            ("NOTICE.txt", b"fixture"),
            *((f"images/{name}", b"fixture") for name in (
                "icon_focus_hd.png", "icon_side_hd.png", "splash_hd.jpg", "splash_fhd.jpg")),
            (SLOT, self.library),
        ]
        self.receipt = dict(role="xupertv-lib", revision=self.revision,
                            version=self.version, sha256=self.expected)
        self.provider_files = {
            "xupertv-lib/src/manifest": sha256(LIBRARY_MANIFEST).hexdigest(),
            "xupertv-lib/src/components/LibraryRoot.xml": sha256(ROOT_XML).hexdigest(),
        }

    def inspect(self, outer, library=None, provider_files=None, *,
                app_inventory=None, library_inventory=None):
        expected, receipt = self.expected, self.receipt
        if library is not None:
            expected = sha256(library).hexdigest()
            receipt = {**receipt, "sha256": expected}
        if app_inventory is None:
            app_inventory = fixture_inventory(self.outer_entries[:-1] + [(SLOT, library or self.library)])
        if library_inventory is None:
            library_inventory = fixture_inventory(self.inner_entries)
        return inspect_embedded_archives(
            fixture_zip(outer), receipt, expected_revision=self.revision,
            expected_version=self.version, expected_sha256=expected,
            expected_provider_files=self.provider_files if provider_files is None else provider_files,
            expected_app_inventory=app_inventory, expected_library_inventory=library_inventory,
        )

    def inspect_inner(self, library, inventory=None, version=None):
        return inspect_inner_library(
            library, expected_version=version or self.version,
            expected_provider_files=self.provider_files,
            expected_library_inventory=(fixture_inventory(self.inner_entries)
                                        if inventory is None else inventory),
        )

    def test_inner_archive_measures_bytes_without_outer_or_authority(self):
        report = self.inspect_inner(self.library)
        self.assertEqual(report["library_sha256"], self.expected)
        self.assertEqual(report["library_bytes"], len(self.library))
        self.assertEqual(report["members"], 3)
        self.assertEqual(report["authorization"], "NOT_CONFERRED")
        self.assertEqual(report["runtime"], "NOT_RUN")

    def test_current_nested_lifecycle_excludes_both_scene_wrappers(self):
        current = self.inner_entries[:-1] + [("components/MainScene/MainScene.brs", b"fixture")]
        report = self.inspect_inner(fixture_zip(current), fixture_inventory(current))
        self.assertEqual(report["members"], 3)
        for added in ("components/MainScene.brs", "components/MainScene.xml",
                      "components/MainScene/MainScene.xml", "components/MainScene.XML"):
            with self.subTest(added=added), self.assertRaises(ValueError):
                entries = current + [(added, b"fixture")]
                self.inspect_inner(fixture_zip(entries), fixture_inventory(entries))
        legacy = self.inner_entries + [("components/mainscene/MainScene.brs", b"fixture")]
        with self.assertRaises(ValueError):
            self.inspect_inner(fixture_zip(legacy), fixture_inventory(legacy))

    def test_inner_archive_rejects_crc_and_projected_inventory_differences(self):
        corrupt = self.library.replace(b"fixture shared lifecycle", b"fixture bruise lifecycle")
        with self.assertRaisesRegex(ValueError, "Invalid embedded ZIP structure"):
            self.inspect_inner(corrupt)
        changed = fixture_zip(self.inner_entries[:-1] +
                              [("components/MainScene.brs", b"fixture edited lifecycle")])
        with self.assertRaisesRegex(ValueError, "inventory digest"):
            self.inspect_inner(changed)

    def test_inner_archive_rejects_version_and_size_limits(self):
        with self.assertRaisesRegex(ValueError, "version differs"):
            self.inspect_inner(self.library, version="2.0.56")
        with patch("embedded_archive_guard.MAX_ARCHIVE_BYTES", 1), self.assertRaises(ValueError):
            self.inspect_inner(self.library)

    def test_valid_structural_evidence_never_authorizes(self):
        result = self.inspect(self.outer_entries)
        self.assertEqual(result["nested_library_sha256"], self.expected)
        self.assertEqual(result["embedded_slot"], "pkg:/" + SLOT)
        self.assertEqual(result["authorization"], "NOT_CONFERRED")
        self.assertEqual(result["runtime"], "NOT_RUN")

    def test_rejects_missing_wrong_duplicate_slots_and_changed_payload(self):
        for entries in (
            self.outer_entries[:-1],
            self.outer_entries[:-1] + [("assets/xupertv-lib.zip", self.library)],
            self.outer_entries + [(SLOT, self.library)],
            self.outer_entries + [("LIB/XUPERTV-LIB.ZIP", self.library)],
            self.outer_entries + [("lib/other.zip", self.library)],
            self.outer_entries[:-1] + [(SLOT, self.library + b"changed")],
            self.outer_entries + [("components/LibraryRoot.xml", ROOT_XML),
                              ("components/MainScene.brs", b"fixture shared lifecycle")],
        ):
            with self.subTest(entries=[name for name, _ in entries]), self.assertRaises(ValueError):
                self.inspect(entries)

    def test_rejects_bad_nested_members_even_with_matching_archive_digest(self):
        for entries in (
            self.inner_entries[1:],
            self.inner_entries[:-1],
            self.inner_entries[:1] + self.inner_entries[2:],
            self.inner_entries + [("MANIFEST", LIBRARY_MANIFEST)],
            self.inner_entries + [("components/LibraryRoot.xml", ROOT_XML),
                              ("components/MainScene.brs", b"fixture shared lifecycle")],
            [("manifest", MANIFEST), *self.inner_entries[1:]],
            [self.inner_entries[0], ("components/LibraryRoot.xml",
                                     b'<component name="LibraryRoot" extends="Scene"/>'), *self.inner_entries[2:]],
            self.inner_entries + [("source/Main.brs", b"wrong role")],
        ):
            with self.subTest(entries=[name for name, _ in entries]), self.assertRaises(ValueError):
                nested = fixture_zip(entries)
                self.inspect(self.outer_entries[:-1] + [(SLOT, nested)], library=nested)

    def test_rejects_mismatched_provider_proof_and_version(self):
        wrong = deepcopy(self.provider_files)
        wrong["xupertv-lib/src/manifest"] = "a" * 64
        with self.assertRaises(ValueError):
            self.inspect(self.outer_entries, provider_files=wrong)
        wrong_app = ("manifest", MANIFEST.replace(b"57", b"56"))
        with self.assertRaises(ValueError):
            self.inspect([wrong_app, *self.outer_entries[1:]])

    def test_rejects_invalid_paths_and_bounded_archive_tables(self):
        with self.assertRaises(ValueError):
            self.inspect(self.outer_entries + [("../unexpected", b"opaque")])
        with patch("embedded_archive_guard.MAX_MEMBERS", 1), self.assertRaises(ValueError):
            self.inspect(self.outer_entries)
        with patch("embedded_archive_guard.MAX_MEMBER_BYTES", 8), self.assertRaises(ValueError):
            self.inspect(self.outer_entries)

    def test_rejects_bad_crc_in_a_digest_matched_nested_member(self):
        nested = self.library.replace(b"fixture shared lifecycle", b"fixture bruise lifecycle")
        self.assertNotEqual(nested, self.library)
        with self.assertRaisesRegex(ValueError, "Invalid embedded ZIP structure"):
            self.inspect(self.outer_entries[:-1] + [(SLOT, nested)], library=nested)

    def test_hash_match_cannot_substitute_for_namespace_or_group_structure(self):
        for manifest, group in (
            (LIBRARY_MANIFEST.replace(b"XuperTVLib", b"OtherLib"), ROOT_XML),
            (LIBRARY_MANIFEST, ROOT_XML.replace(b'extends="Group"', b'extends="Scene"')),
        ):
            with self.subTest(manifest=manifest, group=group):
                nested = fixture_zip([("manifest", manifest), ("components/LibraryRoot.xml", group),
                                      self.inner_entries[2]])
                matched = {
                    "xupertv-lib/src/manifest": sha256(manifest).hexdigest(),
                    "xupertv-lib/src/components/LibraryRoot.xml": sha256(group).hexdigest(),
                }
                with self.assertRaisesRegex(ValueError, "library provider|LibraryRoot Group"):
                    self.inspect(self.outer_entries[:-1] + [(SLOT, nested)], library=nested,
                                 provider_files=matched,
                                 library_inventory=fixture_inventory([
                                     ("manifest", manifest), ("components/LibraryRoot.xml", group),
                                     self.inner_entries[2],
                                 ]))

    def test_manipulated_host_script_with_valid_zip_crc_is_rejected(self):
        script = "components/BootstrapScene/BootstrapScene.brs"
        modified = [(name, b"changed" if name == script else data)
                    for name, data in self.outer_entries]
        with self.assertRaisesRegex(ValueError, "inventory digest"):
            self.inspect(modified)

    def test_manipulated_nested_script_cannot_reuse_original_member_inventory(self):
        modified = [(name, data.replace(b"shared", b"edited")) for name, data in self.inner_entries]
        nested = fixture_zip(modified)
        with self.assertRaisesRegex(ValueError, "inventory digest"):
            self.inspect(self.outer_entries[:-1] + [(SLOT, nested)], library=nested)

    def test_rejects_missing_extra_wrong_size_and_malformed_inventory(self):
        expected = fixture_inventory(self.outer_entries)
        for inventory in (
            {name: value for name, value in expected.items() if name != "manifest"},
            {**expected, "images/extra.jpg": expected["manifest"]},
            {**expected, "manifest": {**expected["manifest"], "bytes": 1}},
            {**expected, "manifest": {**expected["manifest"], "bytes": True}},
            {**expected, "manifest": {**expected["manifest"], "sha256": ""}},
        ):
            with self.subTest(inventory=inventory), self.assertRaises(ValueError):
                self.inspect(self.outer_entries, app_inventory=inventory)
        wrong_nested = fixture_inventory(self.inner_entries)
        wrong_nested["manifest"]["bytes"] += 1
        with self.assertRaisesRegex(ValueError, "inventory size"):
            self.inspect(self.outer_entries, library_inventory=wrong_nested)

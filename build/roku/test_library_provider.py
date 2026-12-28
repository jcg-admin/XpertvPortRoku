"""Comprueba la política exacta de proveedor sin producir artefactos."""

import unittest

from library_provider import inspect_provider


MANIFEST = b"title=XuperTV Library\nrsg_version=1.3\nsg_component_libs_provided=XuperTVLib\n"
ROOT_XML = b'<component name="LibraryRoot" extends="Group"/>'


class LibraryProviderTest(unittest.TestCase):
    def test_exact_source_provider(self):
        self.assertEqual(inspect_provider(MANIFEST, ROOT_XML), {
            "provider": "XuperTVLib", "rsg_version": "1.3", "qualified_root": "XuperTVLib:LibraryRoot",
        })

    def test_manifest_rejects_missing_duplicate_or_different_declarations(self):
        for invalid in (
            b"",
            MANIFEST.replace(b"XuperTVLib", b"OtherLib"),
            MANIFEST.replace(b"XuperTVLib", b"XupertvLib"),
            MANIFEST.replace(b"XuperTVLib", b"XuperTVLib,OtherLib"),
            MANIFEST.replace(b"1.3", b"1.2"),
            MANIFEST.replace(b"1.3", b""),
            MANIFEST + b"rsg_version=1.3\n",
            MANIFEST + b" RSG_VERSION = 1.2\n",
            MANIFEST + b"sg_component_libs_provided=XuperTVLib\n",
            b"# sg_component_libs_provided=XuperTVLib\nrsg_version=1.3\n",
        ):
            with self.subTest(manifest=invalid), self.assertRaises(ValueError):
                inspect_provider(invalid, ROOT_XML)

    def test_missing_or_non_group_root_cannot_prove_namespace(self):
        for invalid in (
            b"",
            b'<component name="LibraryRoot" extends="Scene"/>',
            b'<component name="Other" extends="Group"/>',
        ):
            with self.subTest(xml=invalid), self.assertRaises(ValueError):
                inspect_provider(MANIFEST, invalid)

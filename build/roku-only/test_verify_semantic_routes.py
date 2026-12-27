"""Prueba la equivalencia de renombres y su validación."""
import unittest

from verify_semantic_routes import check_references, migrated, verify


class TestSemanticRoutes(unittest.TestCase):
    def setUp(self):
        self.before = {"a.brs": b"sub Main(): end sub",
                       "c.xml": b'<component><script uri="pkg:/a.brs"/></component>'}
        self.move = {"a.brs": "semantic.brs"}

    def test_keep_code_and_rewrite_exact_uri(self):
        after = migrated(self.before, self.move)
        self.assertEqual(after["semantic.brs"], self.before["a.brs"])
        verify(self.before, after, self.move)

    def test_reject_wrong_case_stale_xml_and_added_behavior(self):
        after = migrated(self.before, self.move)
        for ref in (b"Semantic.brs", b"a.brs"):
            with self.subTest(ref=ref), self.assertRaisesRegex(ValueError, "missing_xml_script"):
                check_references(dict(after, **{"c.xml": after["c.xml"].replace(b"semantic.brs", ref)}))
        with self.assertRaisesRegex(ValueError, "unrelated_code_or_inventory_delta"):
            verify(self.before, dict(after, **{"semantic.brs": b"changed"}), self.move)

    def test_reject_collisions_and_nonrelative_paths(self):
        for target in ("../escape.brs", "/absolute.brs", "folder//alias.brs", "a.brs"):
            with self.subTest(target=target), self.assertRaisesRegex(ValueError, "invalid_rename_mapping"):
                migrated(self.before, {"a.brs": target})

    def test_xml_script_target_must_be_script_source(self):
        files = {"source/Valid.bs": b"", "images/Poster.png": b"fixture"}
        for target in ("source/Valid.bs", "images/Poster.png"):
            files["Component.xml"] = f'<component><script uri="pkg:/{target}"/></component>'.encode()
            if target.endswith(".bs"):
                check_references(files)
            else:
                with self.assertRaisesRegex(ValueError, "invalid_xml_script_type"):
                    check_references(files)

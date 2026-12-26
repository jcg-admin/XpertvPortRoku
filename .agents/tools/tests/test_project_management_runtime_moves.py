"""Pruebas de la proyección histórica tras la migración de rutas."""

import unittest
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from project_management_runtime_moves import normalize_imports, unique_object


class RuntimeMovesTest(unittest.TestCase):

    def test_preserves_unrelated_xml_and_reverses_two_exact_imports(self):
        current = b"<script uri='pkg:/source/a.brs'/><script uri=\"pkg:/source/b.brs\"/>"
        expected = b"<script uri='pkg:/source/123.brs'/><script uri=\"pkg:/source/234.brs\"/>"
        self.assertEqual(normalize_imports(current, {
            "source/a.brs": "source/123.brs", "source/b.brs": "source/234.brs",
        }), expected)

    def test_refuses_missing_stale_duplicate_and_partial_uri(self):
        moves = {"source/a.brs": "source/123.brs"}
        for xml in (b"", b"'pkg:/source/123.brs'", b"'pkg:/source/a.brs.bak'",
                    b"\"pkg:/source/a.brs\" 'pkg:/source/a.brs'"):
            with self.subTest(xml=xml), self.assertRaises(ValueError):
                normalize_imports(xml, moves)

    def test_refuses_duplicate_registry_keys(self):
        with self.assertRaisesRegex(ValueError, "Duplicate"):
            unique_object([("source/123.brs", "source/a.brs"),
                           ("source/123.brs", "source/b.brs")])

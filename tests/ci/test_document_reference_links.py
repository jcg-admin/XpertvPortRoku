"""Comprueba navegación documental explícita sin interpretar datos literales."""

import importlib.util
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location(
    "document_audit", ROOT / ".agents/tools/coord_document_audit.py"
)
AUDIT = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(AUDIT)


class DocumentReferenceLinksTest(unittest.TestCase):
    def setUp(self):
        self.source = "doc/architecture/index.rst"
        self.documents = {
            self.source: ".. _architecture:\n",
            "doc/engineering/provenance.rst": ".. _verified-origin:\n",
        }

    def test_relative_document_and_explicit_anchor(self):
        text = "`Procedencia <../engineering/provenance.rst#verified-origin>`_"
        self.assertEqual(
            AUDIT.document_link_findings(self.source, text, self.documents), []
        )

    def test_repository_relative_target_is_not_source_relative(self):
        text = "`Procedencia <doc/engineering/provenance.rst>`_"
        findings = AUDIT.document_link_findings(self.source, text, self.documents)
        self.assertEqual([item["reason"] for item in findings], ["missing_destination"])

    def test_missing_destination_and_anchor(self):
        text = (
            "`Ausente <../engineering/absent.rst>`_\n"
            "`Sección <../engineering/provenance.rst#missing>`_"
        )
        findings = AUDIT.document_link_findings(self.source, text, self.documents)
        self.assertEqual(
            [item["reason"] for item in findings],
            ["missing_destination", "unverified_anchor"],
        )

    def test_ignore_literal_data_external_links_and_code(self):
        text = (
            "Ruta histórica ``doc/old.rst``.\n"
            "`Cita <https://example.test/doc/old.rst>`_.\n"
            ".. code-block:: rst\n\n"
            "   `Ejemplo <doc/old.rst>`_\n\n"
            "Ruta operativa ``doc/current.rst``."
        )
        self.assertEqual(
            AUDIT.document_link_findings(self.source, text, self.documents), []
        )

    def test_markdown_uses_consumer_directory(self):
        text = "[Correcto](../../doc/engineering/provenance.rst)"
        self.assertEqual(
            AUDIT.document_link_findings(".agents/roles/example.md", text, self.documents),
            [],
        )
        findings = AUDIT.document_link_findings(
            ".agents/roles/example.md",
            "[Incorrecto](doc/engineering/provenance.rst)",
            self.documents,
        )
        self.assertEqual([item["reason"] for item in findings], ["missing_destination"])


if __name__ == "__main__":
    unittest.main()

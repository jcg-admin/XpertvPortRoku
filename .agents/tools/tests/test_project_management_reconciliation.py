"""Prueba el modelo ampliado con oráculos estructurales y fallas discriminantes."""

import copy
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import project_management as management
import project_management_reconciliation as audit


class ReconciliationTest(unittest.TestCase):
    """Controla exhaustividad sin confundirla con verificación de producto."""

    @classmethod
    def setUpClass(cls):
        cls.root = management.ROOT
        cls.model = management.build(cls.root)
        cls.catalog = audit.read(cls.root, audit.CONTROL)

    def rows(self, name):
        """Obtiene las filas de una vista de auditoría."""
        return self.model["sheets"][name]["rows"]

    def test_document_and_unit_population_uses_head_and_identity(self):
        tracked = {p.decode() for p in audit.git(self.root, "ls-files", "-z", "--", "doc").split(b"\0") if p}
        head = {p.decode() for p in audit.git(self.root, "ls-tree", "-rz", "--name-only", "HEAD", "--", "doc").split(b"\0") if p}
        docs = {row[0] for row in self.rows("Document Inventory")}
        self.assertEqual(tracked | head, docs)
        registry = audit.read(self.root, audit.REGISTRY)
        units = {x["id"] for doc in registry["documents"] for x in doc["units"]}
        self.assertEqual(units, {row[0] for row in self.rows("Knowledge Unit Audit")})
        self.assertEqual(len(units), len(self.rows("Knowledge Unit Audit")))
        self.assertNotEqual(len([r for r in self.rows("Knowledge Unit Audit") if r[11].startswith("pending")]), 0)

    def test_new_tracked_document_is_not_silently_omitted(self):
        original = audit.git
        def tracked_with_fixture(root, *args):
            value = original(root, *args)
            return value + b"doc/requirements/fixture-new-family.rst\0" if args[0] == "ls-files" else value
        with patch.object(audit, "git", side_effect=tracked_with_fixture):
            docs, _, _, _ = audit.knowledge_inventory(self.root, self.catalog)
        row = next(x for x in docs if x[0].endswith("fixture-new-family.rst"))
        self.assertEqual(row[7], "missing")
        self.assertEqual(row[9], "staged_addition")

    def test_adding_portal_source_declaration_is_detected(self):
        original = audit.blocks(self.root, audit.PORTAL, r"NET-RQ-\d+")
        extended = dict(original, **{"NET-RQ-99": ("Fixture", "doc/requirements/portal-trust.rst:1")})
        with patch.object(audit, "blocks", return_value=extended):
            with self.assertRaisesRegex(ValueError, "Unreconciled Portal"):
                audit.requirements_catalog(self.root, self.catalog, {}, {}, [])

    def test_line_shift_changes_locator_not_identity(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            path = root / "authority.rst"
            path.write_text("* NET-RQ-01: Check the criterion.\n", encoding="utf-8")
            a = audit.blocks(root, "authority.rst", r"NET-RQ-\d+")
            path.write_text("\n\n* NET-RQ-01: Check the criterion.\n", encoding="utf-8")
            b = audit.blocks(root, "authority.rst", r"NET-RQ-\d+")
            self.assertEqual(list(a), list(b))
            self.assertEqual(a["NET-RQ-01"][0], b["NET-RQ-01"][0])
            self.assertNotEqual(a["NET-RQ-01"][1], b["NET-RQ-01"][1])

    def test_preserves_many_to_many_and_orphans_fail(self):
        sheets = copy.deepcopy(self.model["sheets"])
        edges = [x for x in sheets["Traceability Matrix"]["rows"] if x[3] != "partial_source_double"]
        edges.append(["NET08-12", "VERIFIES", "NET-RQ-04", "test_fixture_only", audit.PORTAL])
        known = {row[0]: row for row in sheets["Candidate Catalog"]["rows"]}
        cases = sheets["Test Cases"]["rows"]
        audit.map_traces(self.root, sheets, self.catalog, known, edges, cases, {})
        case = next(row for row in cases if row[0] == "NET08-12")
        self.assertEqual(set(case[10].split(" | ")), {"NET-RQ-02", "NET-RQ-04"})
        edges.append(["nonexistent-case", "VERIFIES", "NET-RQ-01", "fixture", audit.PORTAL])
        with self.assertRaisesRegex(ValueError, "Orphan verification"):
            audit.map_traces(self.root, sheets, self.catalog, known, edges, cases, {})

    def test_campaign_families_and_qualification_are_separate(self):
        cohorts = {row[0]: (row[1], row[2]) for row in self.rows("Campaign Results")}
        self.assertEqual(cohorts["NET08"], (22, "source_double"))
        self.assertEqual(cohorts["Portal E"][0] + cohorts["Portal E dynamic"][0], 38)
        self.assertEqual(cohorts["Portal M"], (16, "abstract_model"))
        self.assertEqual(cohorts["Roku AS/AT/SK"][0], 14)
        self.assertTrue(any(row[0] == "AS01" and row[3] == "CHARACTERIZED" for row in self.rows("Test Cases")))
        for row in self.rows("Campaign Context Links"):
            self.assertNotEqual(row[2], "VERIFIES")

    def test_babok_attribute_population_and_provenance(self):
        from openpyxl import load_workbook
        path = Path(os.environ.get("XPR_BABOK_TEMPLATE", self.root.parent / "reproduction_inputs/project-management-template.xlsx"))
        self.assertEqual(audit.digest(path.read_bytes()), self.catalog["template"]["sha256"])
        workbook = load_workbook(path, read_only=True)
        source_names = [cell.value for ref in workbook.defined_names["NonFunctional"].destinations
                        for row in workbook[ref[0]][ref[1]] for cell in row]
        workbook.close()
        self.assertEqual(source_names, [r[0] for r in self.rows("NFR Attributes")])
        self.assertEqual(len(set(source_names)), 24)

    def test_documentary_controls_and_business_boundaries(self):
        self.assertEqual(len(self.rows("Capabilities")), 7)
        self.assertEqual(len(self.rows("Use Cases")), 4)
        self.assertEqual(len(self.rows("System Actors")), 5)
        self.assertEqual(len(self.rows("Recovered Processes")), 5)
        self.assertEqual(len(self.rows("Failure Conditions")), 6)
        self.assertEqual(len([row for row in self.rows("Risks") if row[2] == "candidate"]), 5)
        self.assertEqual({row[0] for row in self.rows("Compliance Matrix") if row[0].startswith("QG")},
                         {f"QG0{part}" for part in range(1, 8)})
        self.assertNotIn("approved", {r[2] for r in self.rows("Business Requirements")})


if __name__ == "__main__":
    unittest.main()

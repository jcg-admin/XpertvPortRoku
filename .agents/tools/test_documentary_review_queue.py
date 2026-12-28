"""Verifica la cola derivada sin alterar el estado de cada unidad."""

from copy import deepcopy
import unittest

from project_management_semantic_review import review_queue


def unit(key, source, state, family="narrative"):
    return [key, "DOC", source, "Heading", "reference", "checksum", 10, 20,
            None, "changed_or_ambiguous", family, state]


class DocumentaryReviewQueueTest(unittest.TestCase):
    def test_assigns_and_sorts_pending_units_without_mutating_the_model(self):
        rows = [
            unit("5", "doc/engineering/support.rst", "pending_semantic_review"),
            unit("4", "doc/requirements/traceability.rst", "pending_revision_reconciliation"),
            unit("3", "doc/engineering/admission.rst", "classified_pending_semantic_review", "engineering_control"),
            unit("2", "doc/architecture/decision.rst", "reviewed_documentary"),
            unit("1", "doc/architecture/decision.rst", "pending_semantic_review"),
        ]
        original = deepcopy(rows)
        queue = review_queue(rows)
        self.assertEqual(rows, original)
        self.assertEqual([entry["unit"] for entry in queue], ["3", "4", "1", "5"])
        self.assertEqual([entry["priority"] for entry in queue], ["P0", "P1", "P1", "P2"])
        self.assertEqual([entry["owner"] for entry in queue],
                         ["Business Analyst", "Business Analyst", "Business Analyst", "Documentation"])
        self.assertEqual([entry["reviewer"] for entry in queue],
                         ["Coordination", "Documentation", "Documentation", "Quality"])
        self.assertEqual(queue[1]["acceptance_criterion"], "reconcile_preimage_and_record_review")
        self.assertEqual(queue[1]["status"], "pending_revision_reconciliation")
        self.assertEqual(queue[1]["indexed_span"], [10, 20])

    def test_rejects_duplicate_identity_even_if_a_row_is_already_reviewed(self):
        with self.assertRaisesRegex(ValueError, "Duplicate"):
            review_queue([
                unit("1", "doc/requirements/a.rst", "reviewed_documentary"),
                unit("1", "doc/requirements/a.rst", "pending_semantic_review"),
            ])


if __name__ == "__main__":
    unittest.main()

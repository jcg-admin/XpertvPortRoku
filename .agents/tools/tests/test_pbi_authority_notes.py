"""Comprueba la separación entre notas operativas y autoridad vigente."""

import hashlib
import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch


sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from project_management_pbi_status import PRODUCT, verify_criterion_authorities


class PbiAuthorityNotesTests(unittest.TestCase):
    def test_notes_do_not_rewrite_original_criterion_authority(self):
        recorded = {"items": [{"id": "pbi", "acceptance": ["exact"]}], "notes": ["historical"]}
        original = json.dumps(recorded).encode()
        control = {"decision_cut": "recorded", "source_sha256": {PRODUCT: hashlib.sha256(original).hexdigest()}}
        with TemporaryDirectory() as folder:
            root = Path(folder)
            source = root / PRODUCT
            source.parent.mkdir(parents=True)
            with patch("project_management_pbi_status.audit.git", return_value=original):
                source.write_text(json.dumps({**recorded, "notes": ["operational"]}), encoding="utf-8")
                verify_criterion_authorities(root, control, [PRODUCT])
                source.write_text(json.dumps({**recorded, "items": []}), encoding="utf-8")
                with self.assertRaisesRegex(ValueError, "criterion authority bytes changed"):
                    verify_criterion_authorities(root, control, [PRODUCT])
                invalid = {**control, "source_sha256": {PRODUCT: "0" * 64}}
                with self.assertRaisesRegex(ValueError, "original PBI authority digest"):
                    verify_criterion_authorities(root, invalid, [PRODUCT])

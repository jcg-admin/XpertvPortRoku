"""Impide atribuir aceptación física o overlays no admitidos al candidato."""
from copy import deepcopy
from pathlib import Path
import sys
from unittest import TestCase
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import project_management_roku_native as candidate

ROOT = Path(__file__).resolve().parents[3]


class RokuSuccessorEvidenceTests(TestCase):
    def test_rejects_adjudication_or_unbuilt_scope(self):
        original = candidate.audit.read
        for edit, message in (("physical", "supported physical disposition"),
                              ("scope", "overlay scope")):
            with self.subTest(edit=edit):
                def read(root, path):
                    row = deepcopy(original(root, path))
                    if path == candidate.C06_SCOPE:
                        if edit == "physical":
                            row["physical_execution"] = "PASS"
                        else:
                            row["fronts"][0]["overlays"].pop()
                    return row
                with patch.object(candidate.audit, "read", read):
                    with self.assertRaisesRegex(ValueError, message):
                        candidate.apply_c06_candidate(ROOT, {}, {})

"""Evita promover campañas documentales o borrar el control negativo."""

from copy import deepcopy
import json
from pathlib import Path
import unittest

import project_management_scoped_termination as termination


ROOT = Path(__file__).resolve().parents[3]


class ScopedTerminationTest(unittest.TestCase):
    def test_windows_matrix_rejects_status_or_duplicate(self):
        source = next((ROOT / ".agents/workspace/bridge-decompilation").rglob(
            "sta-qualification-matrix.json"))
        data = json.loads(source.read_bytes())
        termination.windows_matrix(data)
        duplicate = deepcopy(data)
        duplicate["rows"][-1] = duplicate["rows"][0]
        data["rows"][0]["profile"]["native_executed"] = True
        for changed in (data, duplicate):
            with self.assertRaisesRegex(ValueError, "STA matrix"):
                termination.windows_matrix(changed)

    def test_audio_model_requires_a_discriminating_negative(self):
        directory = (ROOT / ".agents/workspace/agent-engineering/runs/coord-termination")
        report = json.loads((directory / "r05-review.json").read_bytes())
        original = json.loads((directory / "r05-replay.json").read_bytes())["results"]
        termination.audio_model(report, original)
        report["cases"][-1]["observed"] = report["cases"][-1]["expected"]
        with self.assertRaisesRegex(ValueError, "audio model"):
            termination.audio_model(report, report["cases"])


    def test_bounded_search_does_not_close_missing_binaries(self):
        directory = (ROOT / ".agents/workspace/agent-engineering/runs/coord-termination")
        report = json.loads((directory / "q02-bounded-search-verification.json").read_bytes())
        source = next((ROOT / ".agents/workspace/roku-build-reconstruction").rglob(
            "artifact-search-new.json"))
        original = json.loads(source.read_bytes())
        termination.bounded_search(report, original)
        report["exact_binary_obligation"] = "completed"
        with self.assertRaisesRegex(ValueError, "bounded search"):
            termination.bounded_search(report, original)

"""Verifica que el cotejo de audio no acepte un salto documental."""

import copy
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import project_management_audio as audio
import project_management_reconciliation as audit


class AudioPostimageTests(unittest.TestCase):
    ROOT = Path(__file__).resolve().parents[3]

    def test_actual_audio_lineage_and_refusal_to_skip_revision(self):
        source = audit.read(self.ROOT, audio.CONTROL)
        self.assertEqual(audio.verify(self.ROOT, source)["postimage_edits"], 3)
        bad = copy.deepcopy(source)
        bad["later"].pop(1)
        with self.assertRaisesRegex(ValueError, "Unadjudicated"):
            audio.verify(self.ROOT, bad)

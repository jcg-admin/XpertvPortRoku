"""Controla los insumos de la entrada local sin consultar GitHub."""

from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import github_app_publication_entry as entry


class EntryTest(unittest.TestCase):
    def test_pinned_remote_observation_and_drift(self):
        carrier_ref = "refs/heads/intake/dot/reviewed-workflow-carrier-fixture"
        carrier, anchor = "a" * 40, "b" * 40
        env = dict(XPR_REVIEWED_WORKFLOW_CARRIER_REF=carrier_ref,
                   XPR_REVIEWED_WORKFLOW_CARRIER_SHA=carrier,
                   XPR_REVIEWED_WORKFLOW_ANCHOR=anchor,
                   XPR_REVIEWED_WORKFLOW_MANIFEST_SHA="c" * 64,
                   XPR_REVIEWED_WORKFLOW_PATH=".github/workflows/reviewed-candidate-fixture.yml")
        self.assertEqual(entry.pins(env)[:3], (carrier_ref, carrier, anchor))
        response = f"{carrier}\t{carrier_ref}\n{anchor}\t{entry.ANCHOR_REF}\n".encode()
        with patch.object(entry, "git", return_value=response) as git:
            self.assertIsNone(entry.checked_tips(Path("."), carrier_ref, carrier, anchor))
            self.assertIn(entry.URL, git.call_args.args)
            with self.assertRaises(entry.PublicationError):
                entry.checked_tips(Path("."), carrier_ref, "d" * 40, anchor)

    def test_exact_carrier_inventory(self):
        good = [f"100644 blob {'a' * 40}\t{name}" for name in entry.MEMBERS]
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)
            with patch.object(entry, "git", side_effect=[("\0".join(good) + "\0").encode(),
                                                         b"1\n", b"x", b"1\n", b"y"]):
                entry.snapshot_inputs(directory, directory, "a" * 40)
            self.assertEqual((directory / "reviewed-workflow.json").read_bytes(), b"x")
            with patch.object(entry, "git",
                              return_value=("\0".join(good + [f"100644 blob {'a' * 40}\textra"]) + "\0").encode()):
                with self.assertRaises(entry.PublicationError):
                    entry.snapshot_inputs(directory, directory, "a" * 40)

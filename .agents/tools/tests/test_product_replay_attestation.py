"""Distingue integridad histórica y vigencia de las fuentes."""

import hashlib
import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch


sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import project_management_product_replay as replay


class ProductReplayAttestationTests(unittest.TestCase):
    def test_historical_attestation_preserves_original_bytes_only(self):
        with TemporaryDirectory() as temp:
            root = Path(temp)

            def git(*args):
                return subprocess.check_output(["git", "-C", temp, *args],
                                               stderr=subprocess.PIPE)

            git("init", "-q")
            git("config", "user.name", "Fixture")
            git("config", "user.email", "fixture@example.invalid")
            receipt_path = root / replay.RECEIPT
            receipt_path.parent.mkdir(parents=True)
            receipt = {"changed_paths": ["source.txt"]}
            receipt_path.write_text(json.dumps(receipt), encoding="utf-8")
            (root / "source.txt").write_bytes(b"original")
            git("add", ".")
            git("commit", "-qm", "Save historical evidence")
            revision = git("rev-parse", "HEAD").decode().strip()
            with patch.object(replay, "REVISION", revision):
                (root / "source.txt").write_bytes(b"successor")
                git("add", ".")
                git("commit", "-qm", "Change current source")
                self.assertEqual(
                    replay.historical_attestation(root),
                    (receipt, {"source.txt": hashlib.sha256(b"original").hexdigest()}),
                )
                receipt_path.write_text("{}", encoding="utf-8")
                with self.assertRaisesRegex(ValueError, "committed bytes"):
                    replay.historical_attestation(root)


if __name__ == "__main__":
    unittest.main()

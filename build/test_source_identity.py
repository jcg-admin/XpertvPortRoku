"""Comprueba la distinción entre bytes Git y bytes del checkout."""

import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


TOOL = Path(__file__).with_name("source_identity.py")


class SourceIdentityTests(unittest.TestCase):
    def test_canonical_blob_is_not_checkout_bytes(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)

            def git(*args):
                return subprocess.check_output(["git", "-C", root, *args])

            git("init", "-q")
            git("config", "core.autocrlf", "false")
            git("config", "core.hooksPath", str(root / "no-hooks"))
            source = root / "Sample.brs"
            canonical = b'sub Main()\nend sub\n'
            source.write_bytes(canonical)
            git("add", "--", source.name)
            git("-c", "user.name=Fixture", "-c", "user.email=fixture@example.invalid",
                "commit", "-qm", "Add source fixture")
            commit = git("rev-parse", "HEAD").decode().strip()
            git("config", "core.autocrlf", "true")
            for checkout in (canonical, canonical.replace(b"\n", b"\r\n")):
                source.write_bytes(checkout)
                result = json.loads(subprocess.check_output(
                    [sys.executable, "-B", TOOL, root, commit, source.name]))
                self.assertEqual(result["revision"], commit)
                self.assertEqual(result["git_blob_sha256"], hashlib.sha256(canonical).hexdigest())
                self.assertEqual(result["worktree_sha256"], hashlib.sha256(checkout).hexdigest())
                self.assertEqual(result["byte_identical"], checkout == canonical)


if __name__ == "__main__":
    unittest.main()

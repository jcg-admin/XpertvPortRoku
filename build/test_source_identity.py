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
                "commit", "--no-gpg-sign", "-qm", "Add source fixture")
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


    def test_source_path_must_be_regular_in_git_and_checkout(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)

            def git(*args):
                return subprocess.check_output(["git", "-C", root, *args])

            git("init", "-q")
            git("config", "core.autocrlf", "false")
            git("config", "core.symlinks", "true")
            git("config", "core.hooksPath", str(root / "no-hooks"))
            sample = root / "Sample.brs"
            other = root / "Other.brs"
            other.write_bytes(b"sub Main()\nend sub\n")

            def link():
                try:
                    sample.symlink_to(other.name)
                except OSError as exc:
                    self.skipTest(f"Symbolic link creation unavailable: {exc}")

            def commit():
                git("add", "--", sample.name)
                git("-c", "user.name=Fixture", "-c", "user.email=fixture@example.invalid",
                    "commit", "--no-gpg-sign", "-qm", "Record source fixture")
                return git("rev-parse", "HEAD").decode().strip()

            sample.write_bytes(other.read_bytes())
            regular_revision = commit()
            sample.unlink()
            link()
            linked_revision = commit()
            for source_revision, checkout_link in ((regular_revision, True),
                                                   (linked_revision, False)):
                with self.subTest(checkout_link=checkout_link):
                    if not checkout_link:
                        sample.unlink()
                        sample.write_bytes(other.name.encode())
                    result = subprocess.run(
                        [sys.executable, "-B", TOOL, root, source_revision, sample.name],
                        capture_output=True, check=False)
                    self.assertEqual(result.returncode, 1, result.stdout)
                    self.assertEqual(result.stdout, b"")
                    self.assertIn(b"regular", result.stderr)


if __name__ == "__main__":
    unittest.main()

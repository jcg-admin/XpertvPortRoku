"""Comprueba la entrada local explícita sin ejecutar las fuentes recibidas."""

import hashlib
import json
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
SOURCE = "xupertv-lib/src/components/VideoPlayer/PlaybackMenuRows.brs"
REF = "refs/heads/feature/reviewed-source-fixture"
ZERO = "0" * 40


def run(*args, repo=ROOT, data=None, check=True):
    return subprocess.run(args, cwd=repo, input=data, capture_output=True, check=check)


class ReviewedSourceIntakeTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory(prefix="reviewed source ")
        self.addCleanup(tmp.cleanup)
        self.directory = Path(tmp.name)
        self.payload = self.directory / "source.bundle"
        self.manifest = self.directory / "review.json"
        self.repo = self.directory / "author"
        self.base = run("git", "rev-parse", "HEAD").stdout.decode().strip()
        run("git", "clone", "--quiet", "--shared", "--no-checkout", str(ROOT), str(self.repo))

    def fixture(self, path=SOURCE):
        def git(*args, data=None):
            return run("git", "-c", "user.name=Nestor Monroy", "-c",
                       "user.email=46802445+NestorMonroy@users.noreply.github.com",
                       *args, repo=self.repo, data=data).stdout.strip().decode()

        git("read-tree", self.base)
        old = git("rev-parse", f"{self.base}:{path}")
        original = run("git", "cat-file", "blob", old, repo=self.repo).stdout
        raw = original + b"\n' Synthetic reviewed source fixture.\n"
        new = git("hash-object", "-w", "--stdin", data=raw)
        git("update-index", "--cacheinfo", f"100644,{new},{path}")
        tree = git("write-tree")
        head = git("commit-tree", tree, "-p", self.base,
                   data=b"Add synthetic source marker\n\nExercise the approved local source intake path.\n")
        git("update-ref", REF, head)
        git("bundle", "create", str(self.payload), REF, f"^{self.base}")
        return dict(version=2, bundle_sha256=hashlib.sha256(self.payload.read_bytes()).hexdigest(),
                    base=self.base, head=head, source_ref=REF, target_ref=REF,
                    commits=[dict(oid=head, parent=self.base, changes=[dict(
                        path=path, status="M", old=old, new=new, mode="100644",
                        size=len(raw), sha256=hashlib.sha256(raw).hexdigest())])])

    def receive(self, record, allow_source=False):
        raw = json.dumps(record).encode()
        self.manifest.write_bytes(raw)
        option = ("--allow-reviewed-source",) if allow_source else ()
        return run("sh", "build/ci/import_reviewed_git_bundle.sh", *option,
                   str(self.payload), str(self.manifest), hashlib.sha256(raw).hexdigest(),
                   ZERO, check=False)

    def test_source_requires_external_opt_in_and_exact_version(self):
        record = self.fixture()
        for version in (1, 2):
            result = self.receive(dict(record, version=version))
            self.assertEqual(result.returncode, 2, result.stdout)
            self.assertEqual(result.stdout, b"")
        result = self.receive(record, allow_source=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn(b"VERIFIED_LOCAL_ONLY", result.stdout)
        self.assertIn(record["head"].encode(), result.stdout)

    def test_other_tracked_source_and_unreviewed_bytes_are_denied(self):
        record = self.fixture("xupertv-app/src/source/Main.brs")
        result = self.receive(record, allow_source=True)
        self.assertEqual(result.returncode, 2, result.stdout)
        self.assertEqual(result.stdout, b"")
        self.payload.unlink()
        record = self.fixture()
        record["commits"][0]["changes"][0]["sha256"] = "a" * 64
        result = self.receive(record, allow_source=True)
        self.assertEqual(result.returncode, 2, result.stdout)
        self.assertEqual(result.stdout, b"")
        self.assertIn(b"Trusted manifest audit denied", result.stderr)

"""Prueba comprobación de bytes, sin usar ni crear el dist de trabajo."""

from hashlib import sha256
import json
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

import verify_distribution as verifier


VERIFIER = Path(__file__).with_name("verify_distribution.py")
REVISION = "1" * 40
OUTPUTS = {
    "roku": "XuperTV-Roku-2.0.50.zip",
    "bridge": "XuperTV-Bridge-2.0.50.exe",
}


class VerifyDistributionTest(unittest.TestCase):
    def setUp(self):
        folder = TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.payload = {name: ("fixture:" + product).encode() for product, name in OUTPUTS.items()}
        products = {
            product: {"path": name, "version": "2.0.50", "size_bytes": len(self.payload[name]),
                      "sha256": sha256(self.payload[name]).hexdigest()}
            for product, name in OUTPUTS.items()
        }
        self.manifest = {
            "git_revision": REVISION, "products": products,
            "toolchain": {"fixture": "0"}, "dependencies": {},
            "verification": {"fixture": "PASS"}, "direction_authorization": "fixture-only",
        }
        self.write_fixture()

    def write_fixture(self):
        manifest = json.dumps(self.manifest).encode()
        files = {**self.payload, "build-manifest.json": manifest}
        for name, data in files.items():
            (self.root / name).write_bytes(data)
        self.checksums = self.root / "checksums.sha256"
        self.checksums.write_bytes("".join(
            f"{sha256(data).hexdigest()}  {name}\n" for name, data in sorted(files.items())
        ).encode())

    def run_cli(self, revision=REVISION, repo=None, env=None):
        options = [] if repo is None else ["--repo", str(repo)]
        return subprocess.run(
            [sys.executable, "-B", str(VERIFIER), str(self.root), "--revision", revision, *options],
            text=True, capture_output=True, check=False, timeout=15, env=env,
        )

    def rejected(self, expected, revision=REVISION):
        result = self.run_cli(revision)
        self.assertEqual(result.returncode, 2, result.stderr)
        self.assertIn(expected, result.stderr)

    def test_verifies_exact_bytes_without_claiming_authorization(self):
        before = {p.name: p.read_bytes() for p in self.root.iterdir()}
        result = self.run_cli()
        self.assertEqual(result.returncode, 0, result.stderr)
        report = json.loads(result.stdout)
        self.assertEqual(report["integrity"], "PASS")
        self.assertEqual(report["products"], 2)
        self.assertEqual(report["authorization"], "NOT_VERIFIED")
        self.assertEqual(report["qualification"], "NOT_VERIFIED")
        self.assertEqual({p.name: p.read_bytes() for p in self.root.iterdir()}, before)

    def test_rejects_modified_artifact_with_same_size(self):
        path = self.root / OUTPUTS["roku"]
        path.write_bytes(b"X" * path.stat().st_size)
        self.rejected(OUTPUTS["roku"])

    def test_rejects_manifest_inconsistent_with_expected_revision(self):
        self.rejected("git_revision", "2" * 40)

    def test_rejects_retired_installer_dependency(self):
        self.manifest["dependencies"]["installer_roku"] = {
            "path": OUTPUTS["roku"], "sha256": sha256(self.payload[OUTPUTS["roku"]]).hexdigest(),
        }
        self.write_fixture()
        self.rejected("installer_roku")

    def test_rejects_installer_as_an_extra_output(self):
        (self.root / "XuperTV-Installer-2.0.50.exe").write_bytes(b"synthetic historic artifact")
        self.rejected("directory contents")

    def test_rejects_duplicate_checksum_rows(self):
        with self.checksums.open("ab") as stream:
            stream.write(self.checksums.read_bytes().splitlines()[0] + b"\n")
        self.rejected("checksums")

    def test_rejects_unsafe_product_version_before_reading_outside(self):
        self.manifest["products"]["roku"]["version"] = "../outside"
        self.write_fixture()
        self.rejected("version")

    def test_checksums_cover_the_bytes_parsed_as_manifest(self):
        filename = "build-manifest.json"
        replacement = json.dumps({**self.manifest, "git_revision": "2" * 40}).encode()
        checksums = self.checksums.read_bytes().replace(
            sha256((self.root / filename).read_bytes()).hexdigest().encode(),
            sha256(replacement).hexdigest().encode(),
        )
        read = verifier.read_small

        def read_and_replace(path):
            data = read(path)
            if path.name == filename:
                path.write_bytes(replacement)
                self.checksums.write_bytes(checksums)
            return data

        with patch.object(verifier, "read_small", side_effect=read_and_replace):
            with self.assertRaisesRegex(ValueError, "Digest differs: build-manifest.json"):
                verifier.verify(self.root, REVISION)

    def test_rejects_extraneous_file(self):
        (self.root / "untracked-release.txt").touch()
        self.rejected("directory contents")

    def create_git_fixture(self):
        folder = TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        repo = Path(folder.name)
        env = {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
        env.update(GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull)

        def git(*args, data=None):
            return subprocess.run(
                ["git", "-C", str(repo), *args], input=data, capture_output=True,
                env=env, check=True, timeout=15,
            ).stdout.decode().strip()

        git("init", "-q")
        git("-c", "user.name=Fixture", "-c", "user.email=fixture@example.invalid",
            "commit", "-q", "--allow-empty", "-m", "Initialize local object fixture")
        return repo, git

    def test_explicit_repository_confirms_only_the_local_commit(self):
        repo, git = self.create_git_fixture()
        revision = git("rev-parse", "HEAD")
        self.manifest["git_revision"] = revision
        self.write_fixture()
        result = self.run_cli(revision, repo)
        self.assertEqual(result.returncode, 0, result.stderr)
        report = json.loads(result.stdout)
        self.assertEqual(report["git_commit"], "VERIFIED_LOCAL_OBJECT")
        self.assertEqual(report["artifact_source_binding"], "NOT_VERIFIED")
        self.assertEqual(report["authorization"], "NOT_VERIFIED")
        self.assertEqual(report["qualification"], "NOT_VERIFIED")

    def test_explicit_repository_rejects_missing_and_noncommit_objects(self):
        repo, git = self.create_git_fixture()
        blob = git("hash-object", "-w", "--stdin", data=b"fixture")
        for revision in (REVISION, blob):
            with self.subTest(revision=revision):
                self.manifest["git_revision"] = revision
                self.write_fixture()
                result = self.run_cli(revision, repo)
                self.assertEqual(result.returncode, 2, result.stdout)
                self.assertIn("exact local Git commit", result.stderr)

    def test_explicit_repository_ignores_git_dir_override(self):
        real_repo, git = self.create_git_fixture()
        other_repo, _ = self.create_git_fixture()
        revision = git("rev-parse", "HEAD")
        # Asegura que el otro repositorio no contenga el commit de la prueba.
        self.manifest["git_revision"] = revision
        self.write_fixture()
        fake_env = dict(os.environ, GIT_DIR=str(real_repo / ".git"))
        empty = other_repo / "isolated.git"
        subprocess.run(["git", "init", "-q", "--bare", str(empty)], capture_output=True,
                       check=True, timeout=15)
        result = self.run_cli(revision, empty, env=fake_env)
        self.assertEqual(result.returncode, 2, result.stdout)
        self.assertIn("exact local Git commit", result.stderr)

    def test_explicit_repository_rejects_symbolic_sha_ref(self):
        repo, git = self.create_git_fixture()
        git("update-ref", f"refs/tags/{REVISION}", git("rev-parse", "HEAD"))
        result = self.run_cli(REVISION, repo)
        self.assertEqual(result.returncode, 2, result.stdout)
        self.assertIn("exact local Git commit", result.stderr)

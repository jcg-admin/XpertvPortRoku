"""Prueba comprobación de bytes, sin usar ni crear el dist de trabajo."""

from hashlib import sha256
import json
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
    "installer": "XuperTV-Installer-2.0.50.exe",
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
            "toolchain": {"fixture": "0"}, "dependencies": {
                "installer_roku": {"path": products["roku"]["path"],
                                   "sha256": products["roku"]["sha256"]},
            },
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

    def run_cli(self, revision=REVISION):
        return subprocess.run(
            [sys.executable, "-B", str(VERIFIER), str(self.root), "--revision", revision],
            text=True, capture_output=True, check=False, timeout=15,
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
        self.assertEqual(report["authorization"], "NOT_VERIFIED")
        self.assertEqual(report["qualification"], "NOT_VERIFIED")
        self.assertEqual({p.name: p.read_bytes() for p in self.root.iterdir()}, before)

    def test_rejects_modified_artifact_with_same_size(self):
        path = self.root / OUTPUTS["roku"]
        path.write_bytes(b"X" * path.stat().st_size)
        self.rejected(OUTPUTS["roku"])

    def test_rejects_manifest_inconsistent_with_expected_revision(self):
        self.rejected("git_revision", "2" * 40)

    def test_rejects_any_installer_input_other_than_own_roku(self):
        self.manifest["dependencies"]["installer_roku"]["sha256"] = "a" * 64
        self.write_fixture()
        self.rejected("installer_roku")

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

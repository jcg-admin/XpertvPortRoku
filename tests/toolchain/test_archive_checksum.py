"""Verifica que los registros de custodia no dependan del fin de línea."""
import hashlib
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest


TOOL = Path(__file__).resolve().parents[2] / "build/toolchain/verify_archive.py"


class ArchiveChecksumTests(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.name = "sdk offline con espacios.zip"
        self.archive = self.root / self.name
        self.payload = b"PK\x03\x04\r\n\x00\x80\xff\n"
        self.archive.write_bytes(self.payload)
        self.manifest = self.root / "sdk.sha512"

    def row(self, algorithm="sha512", mode=" "):
        digest = hashlib.new(algorithm, self.payload).hexdigest()
        return f"{digest} {mode}{self.name}".encode("utf-8")

    def run_check(self, *args):
        return subprocess.run(
            [sys.executable, "-B", TOOL, self.manifest, *args],
            cwd=self.root.parent, capture_output=True, timeout=10,
        )

    def test_accepts_lf_and_windows_crlf_without_changing_archive_bytes(self):
        for ending in (b"\n", b"\r\n"):
            for mode in (" ", "*"):
                with self.subTest(ending=ending, mode=mode):
                    row = self.row(mode=mode) + ending
                    self.manifest.write_bytes(row)
                    result = self.run_check()
                    self.assertEqual(result.returncode, 0, result.stderr)
                    self.assertIn(self.name.encode(), result.stdout)
                    self.assertEqual(self.manifest.read_bytes(), row)
                    self.assertEqual(self.archive.read_bytes(), self.payload)

    def test_fails_for_corruption_and_missing_archive(self):
        self.manifest.write_bytes(self.row() + b"\r\n")
        self.archive.write_bytes(self.payload.replace(b"\r\n", b"\n"))
        corrupt = self.run_check()
        self.assertEqual(corrupt.returncode, 1)
        self.assertIn(b"checksum_mismatch", corrupt.stderr)
        self.archive.unlink()
        missing = self.run_check()
        self.assertEqual(missing.returncode, 1)
        self.assertIn(b"archive_missing", missing.stderr)

    def test_rejects_unsafe_or_duplicate_manifest_entries(self):
        for manifest in (
            self.row() + b"\r\n" + self.row() + b"\r\n",
            self.row().replace(self.name.encode(), b"../sdk.zip") + b"\r\n",
            self.row().replace(self.name.encode(), b"C:artifact.zip") + b"\r\n",
            self.row() + b"\r",
            b"",
        ):
            with self.subTest(manifest=manifest):
                self.manifest.write_bytes(manifest)
                self.assertEqual(self.run_check().returncode, 1)

    def test_accepts_existing_sha256_manifest_style(self):
        pin = self.root / "pins.sha256"
        pin.write_bytes(self.row(algorithm="sha256") + b"\n")
        result = subprocess.run(
            [sys.executable, "-B", TOOL, pin, "--algorithm", "sha256",
             "--artifact-root", self.root],
            cwd=self.root.parent, capture_output=True, timeout=10,
        )
        self.assertEqual(result.returncode, 0, result.stderr)

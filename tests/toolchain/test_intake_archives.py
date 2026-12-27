"""Comprueba la custodia Windows Windows x64 en directorios locales sintéticos."""
import hashlib
from pathlib import Path
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest


TOOLS = Path(__file__).resolve().parents[2] / "build/toolchain"
SDK = "dotnet-sdk-8.0.428-win-x64.zip"
REFS = "net48.nupkg"


class OfflineIntakeTests(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory(prefix="xpr space ")
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.staging = self.root / "source archives"
        self.cache = self.root / "local cache"
        self.tools = self.root / "synthetic tools"
        self.staging.mkdir()
        self.tools.mkdir()
        for name in ("intake_archives.py", "verify_archive.py", "acquire_x02.py"):
            src = TOOLS / name
            if src.is_file():
                shutil.copyfile(src, self.tools / name)
        self.payloads = {SDK: b"SDK\r\n\0\xff", REFS: b"Refs\n\r\n\0\xff"}
        for name, data in self.payloads.items():
            (self.staging / name).write_bytes(data)
        (self.tools / "downloads.sha512").write_bytes(
            f"{hashlib.sha512(self.payloads[SDK]).hexdigest()}  {SDK}\r\n".encode())
        (self.tools / "downloads.sha256").write_bytes(
            (f"{'0' * 64}  dotnet-sdk-8.0.428-linux-x64.tar.gz\n"
             f"{hashlib.sha256(self.payloads[REFS]).hexdigest()}  {REFS}\n").encode())

    def invoke(self):
        return subprocess.run(
            [sys.executable, "-B", self.tools / "intake_archives.py",
             "--profile", "windows-x64", "--staging", self.staging, "--cache", self.cache],
            cwd=self.root, capture_output=True, timeout=15,
        )

    def test_intake_then_reuse_without_staging(self):
        result = self.invoke()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.count(b"stored"), 2)
        self.assertEqual(set(p.name for p in self.cache.iterdir()), {SDK, REFS})
        stamps = {name: (self.cache / name).stat().st_mtime_ns for name in self.payloads}
        for name, data in self.payloads.items():
            self.assertEqual((self.cache / name).read_bytes(), data)
            self.assertEqual((self.staging / name).read_bytes(), data)
        shutil.rmtree(self.staging)
        result = self.invoke()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.count(b"reused"), 2)
        self.assertEqual(stamps, {name: (self.cache / name).stat().st_mtime_ns
                                  for name in self.payloads})

    def test_rejects_corrupt_or_missing_staging_without_partial_intake(self):
        for mode in ("corrupt", "missing"):
            with self.subTest(mode=mode):
                archive = self.staging / REFS
                if mode == "corrupt":
                    archive.write_bytes(b"changed")
                else:
                    archive.unlink()
                result = self.invoke()
                self.assertEqual(result.returncode, 1, result.stderr)
                self.assertIn(b"checksum_mismatch" if mode == "corrupt" else b"archive_missing",
                              result.stderr)
                self.assertFalse(list(self.cache.iterdir()) if self.cache.exists() else [])
                self.assertEqual(result.stdout, b"")

    def test_rejects_corrupt_cache_without_replacing_from_staging(self):
        self.cache.mkdir()
        existing = self.cache / SDK
        existing.write_bytes(b"untrusted")
        result = self.invoke()
        self.assertEqual(result.returncode, 1, result.stderr)
        self.assertIn(b"checksum_mismatch", result.stderr)
        self.assertEqual(existing.read_bytes(), b"untrusted")
        self.assertEqual(list(self.cache.iterdir()), [existing])

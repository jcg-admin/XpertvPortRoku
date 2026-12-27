"""Comprueba la admisión de pares multimedia sin ejecutar sus archivos."""

import hashlib
import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest


TOOL = Path(__file__).with_name("verify_media_tools.py")


class MediaCustodyTests(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory(prefix="xpr media ")
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.bin = self.root / "verified tools"
        self.bin.mkdir()
        self.manifest = self.root / "media pin.json"
        data = {"ffmpeg.exe": b"MZ\r\n\0ffmpeg", "ffprobe.exe": b"MZ\n\0ffprobe"}
        for name, payload in data.items():
            (self.bin / name).write_bytes(payload)
        self.record = {
            "schema": "xpr_media_tools_v1",
            "platform": "windows-x64",
            "version": "1.2.3-fixture",
            "source_url": "https://releases.example.invalid/ffmpeg-x64.zip",
            "sha256": {name: hashlib.sha256(payload).hexdigest()
                       for name, payload in data.items()},
        }

    def verify(self, supplied_pin=None):
        raw = json.dumps(self.record, indent=2).encode().replace(b"\n", b"\r\n")
        self.manifest.write_bytes(raw)
        return subprocess.run(
            [sys.executable, "-B", TOOL, "--manifest", self.manifest,
             "--manifest-sha256", supplied_pin or hashlib.sha256(raw).hexdigest(),
             "--artifact-root", self.bin],
            cwd=self.root, capture_output=True, timeout=10,
        )

    def test_verifies_only_exact_pair_without_executing_it(self):
        result = self.verify()
        self.assertEqual(result.returncode, 0, result.stderr)
        receipt = json.loads(result.stdout)
        self.assertEqual(receipt["status"], "VERIFIED_BYTES_ONLY")
        self.assertEqual(receipt["media_execution"], "NOT_RUN")
        self.assertEqual(receipt["manifest_sha256"],
                         hashlib.sha256(self.manifest.read_bytes()).hexdigest())
        for field in ("source_url", "version", "platform", "sha256"):
            self.assertEqual(receipt[field], self.record[field])

    def test_fails_if_a_member_is_missing_or_has_changed(self):
        tool = self.bin / "ffprobe.exe"
        for corrupt in (True, False):
            with self.subTest(corrupt=corrupt):
                if corrupt:
                    tool.write_bytes(b"incorrect")
                else:
                    tool.unlink()
                result = self.verify()
                self.assertEqual(result.returncode, 1, result.stderr)
                self.assertIn(b"checksum_mismatch" if corrupt else b"archive_missing", result.stderr)
                self.assertEqual(result.stdout, b"")

    def test_rejects_unpinned_or_incomplete_records(self):
        result = self.verify("d" * 64)
        self.assertEqual(result.returncode, 1, result.stderr)
        self.assertIn(b"media_manifest_mismatch", result.stderr)
        self.record["sha256"]["unrelated.exe"] = self.record["sha256"].pop("ffprobe.exe")
        result = self.verify()
        self.assertEqual(result.returncode, 1, result.stderr)
        self.assertIn(b"invalid_media_pair", result.stderr)

    def test_rejects_platform_and_source_mismatch(self):
        self.record["platform"] = "linux-x64"
        self.assertEqual(self.verify().returncode, 1)
        self.record["platform"] = "windows-x64"
        self.record["source_url"] = "file:///local/archive.zip"
        self.assertEqual(self.verify().returncode, 1)

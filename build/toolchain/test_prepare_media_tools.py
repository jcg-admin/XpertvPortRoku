"""Prueba la preparación offline con archivos ZIP inocuos."""

import hashlib
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import Mock
from zipfile import BadZipFile, ZipFile, ZipInfo

from prepare_media_tools import prepare_media_tools, select_members
from verify_media_tools import verify_media_tools


class PrepareMediaToolsTests(unittest.TestCase):
    def setUp(self):
        temporary = TemporaryDirectory(prefix="xpr media archive ")
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        self.archive = self.root / "example-release.zip"
        self.name = self.archive.stem
        self.output = self.root / "test tools"
        self.payload = {"ffmpeg.exe": b"fixture-ffmpeg", "ffprobe.exe": b"fixture-ffprobe"}

    def make_archive(self, entries):
        with ZipFile(self.archive, "w") as archive:
            for key, data in entries.items():
                archive.writestr(key, data)
        return {
            "archive_filename": self.archive.name,
            "archive_size_bytes": self.archive.stat().st_size,
            "archive_sha256": hashlib.sha256(self.archive.read_bytes()).hexdigest(),
            "version": "n1.2.3-fixture",
            "source_url": "https://example.invalid/example-release.zip",
        }

    def exact_entries(self):
        return {f"{self.name}/bin/{name}": data for name, data in self.payload.items()}

    def test_prepare_exact_pair_for_existing_verifier(self):
        entries = self.exact_entries()
        entries["../unrelated.txt"] = b"not consumed"
        pin = self.make_archive(entries)
        receipt = prepare_media_tools(self.archive, self.output, pin)
        manifest = self.output / "media-tools.json"
        self.assertEqual(receipt["status"], "PREPARED_PENDING_APPROVAL")
        self.assertEqual(receipt["media_execution"], "NOT_RUN")
        for name, data in self.payload.items():
            self.assertEqual((self.output / "bin" / name).read_bytes(), data)
        self.assertFalse((self.root / "unrelated.txt").exists())
        self.assertEqual(verify_media_tools(manifest, receipt["manifest_sha256"],
                                            self.output / "bin")["status"], "VERIFIED_BYTES_ONLY")
        with self.assertRaises(FileExistsError):
            prepare_media_tools(self.archive, self.output, pin)

    def test_wrong_digest_blocks_before_even_parsing_zip(self):
        pin = self.make_archive(self.exact_entries())
        self.archive.write_bytes(b"X" * pin["archive_size_bytes"])
        with self.assertRaisesRegex(ValueError, "media_archive_checksum_mismatch"):
            prepare_media_tools(self.archive, self.output, pin)
        self.assertFalse(self.output.exists())

    def test_rejects_member_from_mixed_release(self):
        entries = self.exact_entries()
        entries["another/bin/ffprobe.exe"] = entries.pop(f"{self.name}/bin/ffprobe.exe")
        pin = self.make_archive(entries)
        with self.assertRaisesRegex(ValueError, "invalid_media_archive_member"):
            prepare_media_tools(self.archive, self.output, pin)
        self.assertFalse(self.output.exists())

    def test_requires_literal_member_names(self):
        first = ZipInfo(f"{self.name}/bin/ffmpeg.exe")
        second = ZipInfo(f"{self.name}/bin/ffprobe.exe")
        first.file_size = second.file_size = 5
        # Modelo del catálogo: el nombre presentado y el original no coinciden.
        second.orig_filename += ".unexpected"
        directory = Mock()
        directory.infolist.return_value = [first, second]
        with self.assertRaisesRegex(ValueError, "invalid_media_archive_member"):
            select_members(directory, self.name)

    def test_cleans_partial_output_when_second_member_crc_fails(self):
        pin = self.make_archive(self.exact_entries())
        data = self.archive.read_bytes()
        payload = self.payload["ffprobe.exe"]
        self.assertEqual(data.count(payload), 1)
        patched = data.replace(payload, b"X" * len(payload))
        self.archive.write_bytes(patched)
        pin["archive_sha256"] = hashlib.sha256(patched).hexdigest()
        with self.assertRaisesRegex(BadZipFile, "Bad CRC"):
            prepare_media_tools(self.archive, self.output, pin)
        self.assertFalse(self.output.exists())
        self.assertEqual(self.archive.read_bytes(), patched)

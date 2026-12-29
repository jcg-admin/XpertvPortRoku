"""Distingue el formato canónico de ZIP con el mismo contenido válido."""

from io import BytesIO
import struct
import unittest
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from embedded_archive_guard import scan_members
from embedded_zip_simulation import _serialize_members
from embedded_zip_canonical import verify_canonical_zip

MEMBERS = {"source/Example.brs": b"print 1\n", "manifest": b"major_version=2\n",
           "locale/es_MX/sinopsis-á.txt": b"", "assets/picture.png": b"not a PNG"}


class CanonicalZipTest(unittest.TestCase):
    def setUp(self):
        self.raw = _serialize_members(MEMBERS)

    def rejects_equivalent(self, raw):
        with ZipFile(BytesIO(raw)) as archive:
            self.assertIsNone(archive.testzip())
            self.assertEqual({name: archive.read(name) for name in scan_members(archive)}, MEMBERS)
        with self.assertRaisesRegex(ValueError, "canonical"):
            verify_canonical_zip(raw)

    def test_accepts_exact_writer_bytes(self):
        self.assertEqual(verify_canonical_zip(self.raw), len(MEMBERS))

    def test_rejects_different_order_method_timestamp_and_permissions(self):
        target = BytesIO()
        with ZipFile(target, "w") as archive:
            for name, data in MEMBERS.items():
                entry = ZipInfo(name, (2026, 12, 28, 12, 0, 0))
                entry.external_attr = 0o100600 << 16
                archive.writestr(entry, data, ZIP_DEFLATED)
        self.rejects_equivalent(target.getvalue())

    def test_rejects_local_header_timestamp_only(self):
        raw = bytearray(self.raw)
        struct.pack_into("<H", raw, 10, 1)
        self.rejects_equivalent(bytes(raw))

    def test_rejects_central_permission_only(self):
        raw = bytearray(self.raw)
        central_offset = struct.unpack_from("<I", raw, len(raw) - 6)[0]
        struct.pack_into("<I", raw, central_offset + 38, 0o100600 << 16)
        self.rejects_equivalent(bytes(raw))

    def test_rejects_archive_prefix_trailer_and_comment(self):
        self.rejects_equivalent(b"prefix" + self.raw)
        self.rejects_equivalent(self.raw + b"trailer")
        target = BytesIO(self.raw)
        with ZipFile(target, "a") as archive:
            archive.comment = b"extra"
        self.rejects_equivalent(target.getvalue())

    def test_rejects_wrong_data_even_with_canonical_headers(self):
        raw = self.raw.replace(b"print 1", b"print 2")
        with self.assertRaisesRegex(ValueError, "CRC"):
            verify_canonical_zip(raw)

    def test_rejects_empty_unsigned_or_truncated_inputs(self):
        for raw in (b"", self.raw[:22], self.raw[:-1], _serialize_members({})):
            with self.subTest(length=len(raw)), self.assertRaises(ValueError):
                verify_canonical_zip(raw)


if __name__ == "__main__":
    unittest.main()

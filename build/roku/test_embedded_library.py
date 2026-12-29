"""Prueba el traspaso de bytes opacos sin crear ni abrir archivos ZIP."""

from hashlib import sha256
import unittest

from embedded_library import plan_embedded_library


class EmbeddedLibraryTest(unittest.TestCase):
    def setUp(self):
        self.payload = b"Opaque synthetic library fixture"
        self.revision = "1" * 40
        self.version = "2.0.57"
        self.digest = sha256(self.payload).hexdigest()
        self.receipt = dict(role="xupertv-lib", revision=self.revision,
                            version=self.version, sha256=self.digest)

    def plan(self, *, payload=None, receipt=None, members=()):
        return plan_embedded_library(
            self.payload if payload is None else payload,
            self.receipt if receipt is None else receipt,
            expected_revision=self.revision, expected_version=self.version,
            expected_sha256=self.digest, app_members=members,
        )

    def test_binds_exact_bytes_to_one_fixed_destination(self):
        result = self.plan(members=("manifest", "lib/another.dat"))
        self.assertEqual(result.member, "lib/xupertv-lib.zip")
        self.assertEqual(result.uri, "pkg:/lib/xupertv-lib.zip")
        self.assertIs(result.payload, self.payload)
        self.assertEqual(result, self.plan())

    def test_rejects_wrong_receipt_identity(self):
        for field, value in (("role", "xupertv-app"), ("version", "2.0.56"),
                             ("revision", "2" * 40), ("sha256", "a" * 64)):
            with self.subTest(field=field), self.assertRaises(ValueError):
                self.plan(receipt={**self.receipt, field: value})

    def test_requires_opaque_bytes_and_complete_receipt(self):
        for payload in (b"", b"corrupt", bytearray(self.payload)):
            with self.subTest(payload=payload), self.assertRaises(ValueError):
                self.plan(payload=payload)
        with self.assertRaises(ValueError):
            self.plan(receipt={})

    def test_rejects_existing_member_and_portable_path_conflicts(self):
        for member in ("lib/xupertv-lib.zip", "LIB/XUPERTV-LIB.ZIP",
                       "lib/xupertv-lib.zip/child", "lib", "LIB/another.dat",
                       r"lib\xupertv-lib.zip", "lib/xupertv-lib.zip."):
            with self.subTest(member=member), self.assertRaises(ValueError):
                self.plan(members=(member,))

    def test_rejects_invalid_expected_identity_even_when_it_matches(self):
        for field, value in (("revision", "HEAD"), ("version", "2.0.057")):
            with self.subTest(field=field), self.assertRaises(ValueError):
                plan_embedded_library(
                    self.payload, {**self.receipt, field: value},
                    expected_revision=value if field == "revision" else self.revision,
                    expected_version=value if field == "version" else self.version,
                    expected_sha256=self.digest, app_members=(),
                )

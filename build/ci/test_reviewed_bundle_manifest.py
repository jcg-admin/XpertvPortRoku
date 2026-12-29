"""Caracteriza un manifiesto previamente autorizado."""

from copy import deepcopy
import json
from pathlib import Path
import tempfile
import unittest

from reviewed_bundle_manifest import digest, read_manifest


class ManifestTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.path = Path(self.temp.name, "review.json")
        self.record = dict(
            version=1, bundle_sha256="a" * 64,
            base="b" * 40, head="c" * 40, source_ref="refs/heads/docs/public-guide",
            target_ref="refs/heads/docs/public-guide",
            commits=[dict(oid="c" * 40, parent="b" * 40, changes=[
                dict(path="doc/quality/public-guide.rst", status="A", old="0" * 40,
                     new="d" * 40, mode="100644", size=10, sha256="e" * 64)
            ])])

    def read(self, record=None, raw=None, sha=None):
        if raw is None:
            raw = json.dumps(record if record is not None else self.record).encode("utf-8")
        self.path.write_bytes(raw)
        return read_manifest(self.path, sha if sha is not None else digest(raw))

    def test_approved_docs_manifest(self):
        self.assertEqual(self.read(), self.record)

    def test_changed_digest_and_duplicate_keys_fail(self):
        with self.assertRaisesRegex(ValueError, "digest"):
            self.read(sha="0" * 64)
        with self.assertRaisesRegex(ValueError, "Duplicate"):
            self.read(raw=b'{"version":1,"version":1}')

    def test_protected_or_different_destination_fails(self):
        for ref in ("refs/heads/develop", "refs/heads/docs/other"):
            record = dict(self.record, target_ref=ref)
            with self.subTest(ref=ref), self.assertRaisesRegex(ValueError, "reference"):
                self.read(record)

    def test_unapproved_history_and_blob_types_fail(self):
        for field, value in (("path", ".github/workflows/receiver.yml"),
                             ("path", "doc/quality/private/secret.rst"),
                             ("mode", "120000"), ("size", 65537)):
            record = deepcopy(self.record)
            record["commits"][0]["changes"][0][field] = value
            with self.subTest(field=field, value=value), self.assertRaisesRegex(ValueError, "Unapproved"):
                self.read(record)
        record = deepcopy(self.record)
        record["commits"][0]["parent"] = "f" * 40
        with self.assertRaisesRegex(ValueError, "ancestry"):
            self.read(record)

    def test_archive_guard_profile_requires_its_switch_and_exact_pair(self):
        from reviewed_bundle_manifest import read_manifest

        ref = "refs/heads/fix/standalone-archive-guard"
        record = dict(self.record, version=3, source_ref=ref, target_ref=ref)
        prototype = self.record["commits"][0]["changes"][0]
        pair = [dict(prototype, path=path, status="M", old="f" * 40) for path in (
            "build/roku/test_embedded_archive_guard.py", "build/roku/embedded_archive_guard.py")]
        record["commits"] = [dict(oid="d" * 40, parent=record["base"], changes=pair[:1]),
                             dict(oid=record["head"], parent="d" * 40, changes=pair[1:])]

        def read_candidate(allow_archive_guard=False):
            raw = json.dumps(record).encode()
            self.path.write_bytes(raw)
            if allow_archive_guard:
                return read_manifest(self.path, digest(raw), allow_archive_guard=True)
            return read_manifest(self.path, digest(raw), allow_reviewed_source=True)

        with self.assertRaisesRegex(ValueError, "Unrecognized"):
            read_candidate()
        self.assertEqual(read_candidate(True), record)
        record["commits"][1]["changes"].append(dict(prototype))
        with self.assertRaisesRegex(ValueError, "Unapproved"):
            read_candidate(True)
        record["commits"] = [dict(oid=record["head"], parent=record["base"], changes=pair[:1])]
        with self.assertRaisesRegex(ValueError, "Expected"):
            read_candidate(True)

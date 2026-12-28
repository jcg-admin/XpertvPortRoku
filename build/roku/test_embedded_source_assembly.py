"""Ejercita el perfil de ensamble sin construir ni escribir un ZIP."""

from hashlib import sha256
import unittest

from embedded_source_assembly import assemble_source_members


class EmbeddedSourceAssemblyTest(unittest.TestCase):
    def setUp(self):
        self.revision = "1" * 40
        self.version = "2.0.57"
        self.original = b'scene = screen.CreateScene("MainScene")\n'
        self.entry = b'scene = screen.CreateScene("BootstrapScene")\n'
        self.payload = b"Opaque dummy library fixture; not an archive."
        self.digest = sha256(self.payload).hexdigest()
        self.members = {"source/Main.brs": self.original, "manifest": b"fixture host manifest"}
        self.artifact = dict(role="xupertv-lib", revision=self.revision, version=self.version, sha256=self.digest)
        self.host = dict(project="xupertv-app", source_revision=self.revision, entry_scene="BootstrapScene",
                         tracked_main_sha256=sha256(self.original).hexdigest(),
                         compiled_main_sha256=sha256(self.entry).hexdigest(),
                         library_archive_present=False, compile="PASS", runtime="NOT_RUN",
                         package_generated=False)

    def assemble(self, *, members=None, entry=None, payload=None, receipt=None, host=None):
        return assemble_source_members(
            self.members if members is None else members, self.entry if entry is None else entry,
            self.payload if payload is None else payload, self.artifact if receipt is None else receipt,
            self.host if host is None else host, revision=self.revision, version=self.version,
            expected_sha256=self.digest,
        )

    def test_one_host_entry_and_exact_local_slot(self):
        result = self.assemble()
        self.assertEqual(list(result), ["lib/xupertv-lib.zip", "manifest", "source/Main.brs"])
        self.assertIs(result["lib/xupertv-lib.zip"], self.payload)
        self.assertEqual(result["source/Main.brs"], self.entry)
        self.assertEqual(self.members["source/Main.brs"], self.original)

    def test_wrong_entry_slot_and_artifact_fail_without_fallback(self):
        for kwargs in (
            {"entry": self.original},
            {"host": {**self.host, "entry_scene": "MainScene"}},
            {"host": {**self.host, "source_revision": "2" * 40}},
            {"payload": b""},
            {"payload": b"corrupt"},
            {"receipt": {**self.artifact, "version": "2.0.56"}},
            {"members": {**self.members, "LIB/XUPERTV-LIB.ZIP": b"occupied"}},
        ):
            with self.subTest(kwargs=kwargs), self.assertRaises(ValueError):
                self.assemble(**kwargs)

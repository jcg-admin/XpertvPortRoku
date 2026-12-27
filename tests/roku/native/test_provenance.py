"""Comprueba la identidad del punto de entrada sin un dispositivo Roku."""

import hashlib
import json
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch
from zipfile import ZipFile

import provenance


def digest(data):
    return hashlib.sha256(data).hexdigest()


class NativeProvenanceTest(unittest.TestCase):
    def setUp(self):
        folder = TemporaryDirectory(prefix="xpr-native-provenance-")
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name).resolve()
        self.env = {key: value for key, value in os.environ.items()
                    if not key.startswith("GIT_")}
        self.env.update(GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull)
        self.git("init", "-q", "-b", "fixture")
        self.git("config", "user.name", "Fixture")
        self.git("config", "user.email", "fixture@example.invalid")
        self.git("commit", "--allow-empty", "-qm", "Start synthetic product")
        self.revision = self.git("rev-parse", "HEAD")
        self.archive = self.root / "fixture.zip"

    def git(self, *args):
        return subprocess.run(["git", *args], cwd=self.root, env=self.env,
                              check=True, capture_output=True, text=True,
                              timeout=10).stdout.strip()

    def register_fixture(self, version, members, entry_point=None):
        major, minor, build = version.split(".")
        files = {
            "manifest": (f"major_version={major}\nminor_version={minor}\n"
                         f"build_version={build}\n").encode(),
            "components/MainScene.xml": b"<component name='MainScene'/>",
            **{name: b"' Inert synthetic fixture\n" for name in members},
        }
        with ZipFile(self.archive, "w") as archive:
            for name, contents in files.items():
                archive.writestr(name, contents)
        raw = self.archive.read_bytes()
        proof = {
            "source_revision": self.revision,
            "candidate_sha256": digest(raw),
            "candidate_bytes": len(raw),
            "files": {name: digest(contents) for name, contents in files.items()},
        }
        (self.root / "receipt.json").write_bytes(json.dumps(proof).encode())
        self.git("add", "--", "receipt.json")
        self.git("commit", "-qm", "Record synthetic inventory")
        record = {"name": "fixture.zip", "revision": self.revision, "sha256": digest(raw),
                  "receipt_revision": self.git("rev-parse", "HEAD"), "proof_path": "receipt.json"}
        if entry_point is not None:
            record["entry_point"] = entry_point
        (self.root / "packages.json").write_bytes(json.dumps({version: record}).encode())
        return raw

    def identify(self, version):
        with patch.object(provenance, "HERE", self.root):
            return provenance.identify(self.archive, version, self.root)

    def test_historical_lowercase_default_remains_valid(self):
        raw = self.register_fixture("2.0.56", ["source/main.brs"])
        proof, verified = self.identify("2.0.56")
        self.assertEqual(verified, raw)
        self.assertEqual(proof["entries"], 3)

    def test_explicit_current_pascalcase_entry_is_valid(self):
        raw = self.register_fixture("2.0.57", ["source/Main.brs"], "source/Main.brs")
        proof, verified = self.identify("2.0.57")
        self.assertEqual(verified, raw)
        self.assertEqual(proof["entries"], 3)

    def test_explicit_pascalcase_does_not_admit_lowercase(self):
        self.register_fixture("2.0.57", ["source/main.brs"], "source/Main.brs")
        with self.assertRaisesRegex(provenance.NativeError, "^archive_inventory_mismatch$"):
            self.identify("2.0.57")

    def test_casing_aliases_do_not_admit_both_entry_points(self):
        self.register_fixture("2.0.57", ["source/Main.brs", "source/MAIN.brs"],
                              "source/Main.brs")
        with self.assertRaisesRegex(provenance.NativeError, "^archive_inventory_mismatch$"):
            self.identify("2.0.57")

    def test_registry_cannot_name_an_arbitrary_entry_point(self):
        self.register_fixture("2.0.57", ["source/main.brs", "source/Other.brs"],
                              "source/Other.brs")
        with self.assertRaisesRegex(provenance.NativeError, "^invalid_archive_entry_point$"):
            self.identify("2.0.57")

    def test_unregistered_version_remains_rejected(self):
        self.register_fixture("2.0.56", ["source/main.brs"])
        with self.assertRaisesRegex(provenance.NativeError, "^unregistered_version$"):
            self.identify("2.0.57")


if __name__ == "__main__":
    unittest.main()

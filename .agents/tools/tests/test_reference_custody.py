"""Comprueba recuperación y admisión con archivos de referencia sintéticos."""

import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
import zipfile

MODULE = Path(__file__).resolve().parents[1] / "roku" / "reference_custody.py"
SPEC = importlib.util.spec_from_file_location("reference_custody", MODULE)
custody = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(custody)


class ReferenceCustodyTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory(prefix="xpr-reference-test-")
        self.addCleanup(directory.cleanup)
        self.lab = Path(directory.name)
        self.incoming = self.lab / "incoming"
        self.archive = self.incoming / "Roku/References/example.zip"
        self.archive.parent.mkdir(parents=True)
        self.record = {"key": "fixture", "filename": "example.zip",
                       "library_path": "/Roku/References/example.zip", "library_version_id": None}
        with zipfile.ZipFile(self.archive, "w") as archive:
            archive.writestr("project/source.js", "const fixture = 'synthetic';")
            archive.writestr("project/fixture.bin", bytes(4))
        self.record.update(sha256=custody.digest(self.archive), bytes=self.archive.stat().st_size)

    def test_restore_reuses_valid_sources_without_incoming(self):
        out = self.lab / "custody"
        report = custody.restore([self.record], out, self.incoming)
        self.archive.unlink()
        self.assertEqual(report, custody.restore([self.record], out))
        self.assertEqual(report[0]["source_files"], 1)

    def test_rejects_same_size_wrong_sha(self):
        self.record["sha256"] = "0" * 64
        with self.assertRaisesRegex(ValueError, "SHA-256 or size mismatch"):
            custody.restore([self.record], self.lab / "custody", self.incoming)

    def test_rejects_altered_extracted_source(self):
        out = self.lab / "custody"
        report = custody.restore([self.record], out, self.incoming)
        changed = out / report[0]["source_tree"] / "project/source.js"
        changed.write_text("changed")
        with self.assertRaisesRegex(ValueError, "SHA-256 or size mismatch"):
            custody.restore([self.record], out)

    def test_rejects_paths_outside_destination(self):
        for path in ("../outside.js", "/outside.js", "C:/outside.js"):
            with self.subTest(path=path):
                with self.assertRaisesRegex(ValueError, "Unsafe archive member path"):
                    custody.safe_member(path)

    def test_plan_keeps_envelope_and_exact_path(self):
        matching = {"path": self.record["library_path"], "size_bytes": self.record["bytes"], "version_id": None}
        data = {"structuredContent": {"items": [
            dict(matching, path="/example.zip"), matching,
        ]}}
        original = json.dumps(data)
        plan = custody.plan_download([self.record], data, "local-input")
        self.assertEqual(plan["selection"], "001")
        self.assertEqual(json.dumps(plan["result"]), original)
        data["structuredContent"]["items"].append(matching)
        with self.assertRaisesRegex(ValueError, "Expected one Library entry"):
            custody.plan_download([self.record], data, "local-input")

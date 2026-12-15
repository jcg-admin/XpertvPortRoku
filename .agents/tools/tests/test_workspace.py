"""Contratos discriminantes con árbol temporal y respuestas Git controladas."""
import hashlib
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
import sys
from pathlib import Path as _ToolPath
sys.path.insert(0, str(_ToolPath(__file__).resolve().parents[1]))
from unittest.mock import patch

if __package__:
    from . import workspace as ws
else:
    import workspace as ws


SHA = "a" * 40
STATE = "PRESERVED_AS_EVIDENCE"


class WorkspaceTest(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.base = self.root / ".agents/workspace"
        self.folder = self.base / "audio-analysis"
        (self.folder / "findings").mkdir(parents=True)
        (self.base / "README.md").write_text("[audio-analysis](audio-analysis/README.md)")
        (self.folder / "README.md").write_text("## Frontera\nObjetivo pendiente.")
        (self.folder / "findings/result.md").write_text("Prueba")
        self.record = dict(activity="audio-analysis", kind="analysis", title="Audio",
                           objective="Comparar", git=SHA, scope="HLS", provenance="original",
                           experimental_conditions="Linux", integration=dict(status=STATE, commit=SHA),
                           reproduction="python3 example.py", limitations="Sin Roku",
                           disposition=STATE, results="Verificado", artifacts=[])
        for name in ("references", "dependencies", "evidence", "target_authorities", "recovery"):
            self.record[name] = [".agents/workspace/README.md"]
        for path in sorted(self.folder.rglob("*.md")):
            data = path.read_bytes()
            rel = path.relative_to(self.root).as_posix()
            self.record["artifacts"].append(dict(
                id=path.stem, type="document", role="resultado", path=rel,
                size=len(data), sha256=hashlib.sha256(data).hexdigest(),
                revision=SHA, provenance="fixture", status="checked", disposition=STATE,
                location=rel, recovery="Git", access="public"))
        self.manifest = self.folder / "manifest.json"
        self.saved = json.dumps(self.record)
        self.manifest.write_text(self.saved)
        self.staged = ""
        mock = patch.object(ws, "git", side_effect=self.git)
        mock.start()
        self.addCleanup(mock.stop)

    def git(self, root, command, *args):
        if command == "rev-list":
            return SHA
        if command == "diff":
            return self.staged
        if command == "rev-parse":
            return SHA
        if command == "ls-tree":
            return ".agents/workspace/audio-analysis/manifest.json\0"
        if command == "show":
            return self.saved
        raise AssertionError(command)

    def reject(self, message, baseline=None):
        with self.assertRaisesRegex(ValueError, message):
            ws.verify(self.root, baseline)

    def test_valid(self):
        self.assertEqual(ws.verify(self.root, SHA), (1, 2))

    def test_missing_manifest(self):
        self.manifest.unlink()
        self.reject("manifest")

    def test_manifest(self):
        for name, value, error in [
            ("objective", None, "objective"), ("activity", "audio", "identidad"),
            ("disposition", "BAD", "disposition"), ("recovery", ["missing"], "missing"),
            ("integration", dict(status=STATE, commit="b"*40), "commit"),
            ("dependencies", [], "dependencies"), ("provenance", " ", "provenance"),
        ]:
            with self.subTest(name=name):
                data = self.record.copy()
                if value is None:
                    del data[name]
                else:
                    data[name] = value
                self.manifest.write_text(json.dumps(data))
                self.reject(error)

    def test_artifacts(self):
        for name, value, error in [
            ("size", 0, "size"), ("sha256", "0"*64, "sha256"), ("path", "../file", "ruta"),
            ("revision", "b"*40, "revision"), ("access", "private", "access"),
            ("disposition", "BAD", "disposition"),
        ]:
            with self.subTest(name=name):
                data = json.loads(self.saved)
                data["artifacts"][0][name] = value
                self.manifest.write_text(json.dumps(data))
                self.reject(error)

    def test_duplicate(self):
        self.record["artifacts"].append(dict(self.record["artifacts"][0], id="otro"))
        self.manifest.write_text(json.dumps(self.record))
        self.reject("duplicad")

    def test_changed_file(self):
        path = self.folder / "findings/result.md"
        path.write_text("prueba")
        self.reject("sha256")
        path.unlink()
        self.reject("result.md")

    def test_undeclared(self):
        (self.folder / "extra.txt").write_text("extra")
        self.reject("declar")

    def test_staged(self):
        self.staged = "research/tmp/raw.cs\0"
        self.reject("public")

    def test_staged_fixture(self):
        self.staged = "research/ilspy/Fixture.cs\0"
        with patch.object(ws.subprocess, "check_output", return_value=b"changed"):
            self.reject("publicaci")

    def test_local_staged_engineering_material(self):
        """Las extensiones no impiden la auditoría local de custodia."""
        self.staged = "\0".join((
            "tests/desktop/NewTests.cs",
            "research/ilspy/Fixture.cs",
            "tests/fixtures/package.zip",
            "research/decompiled/Bridge.cs",
            "tests/bin/Runner.exe",
        )) + "\0"
        self.assertEqual(ws.verify(self.root, SHA, publication=False), (1, 2))
        self.reject("public")

    def test_local_private_material(self):
        """La custodia privada no obliga a declarar publicación pública."""
        path = self.folder / "findings" / "fixture.zip"
        raw = b"fixture identity only"
        path.write_bytes(raw)
        item = dict(self.record["artifacts"][0], id="private-fixture",
                    path=path.relative_to(self.root).as_posix(),
                    size=len(raw), sha256=hashlib.sha256(raw).hexdigest(),
                    access="private")
        self.record["artifacts"].append(item)
        self.manifest.write_text(json.dumps(self.record))
        self.assertEqual(ws.verify(self.root, publication=False), (1, 3))
        self.reject("public")
        path.write_bytes(b"changed bytes, same id")
        with self.assertRaisesRegex(ValueError, "sha256|size"):
            ws.verify(self.root, publication=False)

    def test_local_revised_source(self):
        """Una nueva identidad de fuente no necesita revisión de publicación."""
        path = self.folder / "findings" / "Revised.cs"
        raw = b"class Revised {}"
        path.write_bytes(raw)
        rel = path.relative_to(self.root).as_posix()
        item = dict(self.record["artifacts"][0], id="revised-source",
                    path=rel, size=len(raw),
                    sha256=hashlib.sha256(raw).hexdigest(), access="private")
        self.record["artifacts"].append(item)
        self.manifest.write_text(json.dumps(self.record))
        with patch.dict(ws.REVIEWED, {rel: "0" * 64}):
            self.assertEqual(ws.verify(self.root, publication=False), (1, 3))
            self.reject("publicaci")

    def test_local_access_remains_explicit(self):
        """La ausencia de revisión externa no permite falsear el acceso."""
        self.record["artifacts"][0]["access"] = "unknown"
        self.manifest.write_text(json.dumps(self.record))
        with self.assertRaisesRegex(ValueError, "access"):
            ws.verify(self.root, publication=False)

    def test_baseline_lost_activity(self):
        self.folder.rename(self.root / "displaced")
        (self.base / "README.md").write_text("# Vacío")
        self.reject("audio-analysis", SHA)

    def test_changed_disposition(self):
        self.record["artifacts"][0]["disposition"] = "DEFERRED"
        self.manifest.write_text(json.dumps(self.record))
        self.reject("disposition", SHA)


if __name__ == "__main__":
    unittest.main()

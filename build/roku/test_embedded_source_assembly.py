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

    def test_independent_library_inventory_excludes_wrapper_and_debug(self):
        from unittest.mock import patch
        from embedded_source_assembly import inventory_bytes, project_library_sources
        prefix = "xupertv-lib/src/"
        tree = {
            "manifest": b"manifest bytes",
            "components/LibraryRoot.xml": (
                b'<component name="LibraryRoot" extends="Group"><children>'
                b'<DebugScreen id="debugScreen" /><Label id="kept" />'
                b'</children></component>'
            ),
            "components/MainScene.xml": b'<component name="MainScene" extends="Scene"/>',
            "components/MainScene.brs": b"shared script",
            "components/DebugScreen.xml": b"developer XML",
            "components/DebugScreen.brs": b"developer script",
            "components/VideoPlayer/bridge/BridgeTask.xml": b"Bridge",
            "components/VideoPlayer/bridge/VideoBridgeFactory.brs": b"Desktop factory",
            "installer/publisher.py": b"custody only",
            "rsc/vod_codecs.json": b"{}",
        }
        entries = [(prefix + name, b"100644", b"blob") for name in tree]
        entries.append(("xupertv-app/src/source/Main.brs", b"100644", b"blob"))
        def read_blob(_, path):
            if path == "build/roku-only/profiles/VideoBridgeFactory.brs":
                return b"Disabled factory"
            return tree[path.removeprefix(prefix)]

        with patch("embedded_source_assembly.blob", side_effect=read_blob), patch(
            "prepare_sources.blob", side_effect=read_blob
        ):
            result = project_library_sources(self.revision, reversed(entries))
        self.assertEqual(list(result), ["components/LibraryRoot.xml", "components/MainScene.brs",
                                       "components/VideoPlayer/bridge/VideoBridgeFactory.brs",
                                       "manifest", "rsc/vod_codecs.json"])
        self.assertEqual(result["components/VideoPlayer/bridge/VideoBridgeFactory.brs"], b"Disabled factory")
        self.assertEqual(result["components/MainScene.brs"], tree["components/MainScene.brs"])
        self.assertNotIn(b"DebugScreen", result["components/LibraryRoot.xml"])
        self.assertIn(b'<Label id="kept"', result["components/LibraryRoot.xml"])
        self.assertEqual(inventory_bytes(result)["components/MainScene.brs"],
                         {"bytes": 13, "sha256": sha256(b"shared script").hexdigest()})

    def test_projects_colocated_scene_and_rejects_mixed_wrapper(self):
        from unittest.mock import patch
        from embedded_source_assembly import project_library_sources
        prefix = "xupertv-lib/src/"
        scene = "components/MainScene/MainScene"
        tree = {
            "manifest": b"manifest bytes",
            "components/LibraryRoot.xml": b'<component name="LibraryRoot" extends="Group"/>',
            scene + ".xml": b'<component name="MainScene" extends="Scene"/>',
            scene + ".brs": b"shared script",
        }
        def projection(members):
            entries = [(prefix + name, b"100644", b"blob") for name in members]
            read_blob = lambda _, path: members[path.removeprefix(prefix)]
            with patch("embedded_source_assembly.blob", side_effect=read_blob):
                return project_library_sources(self.revision, entries)
        projected = projection(tree)
        self.assertEqual(projected[scene + ".brs"], b"shared script")
        self.assertNotIn(scene + ".xml", projected)
        with self.assertRaisesRegex(ValueError, "Ambiguous.*MainScene"):
            projection({**tree, "components/MainScene.xml": tree[scene + ".xml"]})
        with self.assertRaisesRegex(ValueError, "Ambiguous.*MainScene"):
            projection({**tree, "components/MainScene.brs": b"duplicate"})

    def test_rejects_unsafe_library_input_before_projection(self):
        from embedded_source_assembly import project_library_sources
        for entries in (
            [("xupertv-lib/src/manifest", b"120000", b"blob")],
            [("xupertv-lib/src/source/Main.brs", b"100644", b"blob")],
            [("xupertv-lib/src/components/libraryroot.xml", b"100644", b"blob")],
            [("xupertv-lib/src/components/debugscreen.xml", b"100644", b"blob")],
        ):
            with self.subTest(entries=entries), self.assertRaises(ValueError):
                project_library_sources(self.revision, entries)

    def test_identity_preserves_exact_entry_and_rejects_mode_mixing(self):
        digest = sha256(self.entry).hexdigest()
        host = dict(self.host, entry_transform="identity",
                    tracked_main_sha256=digest, compiled_main_sha256=digest)
        members = {**self.members, "source/Main.brs": self.entry}
        def plan(data, report, identity):
            return assemble_source_members(
                members, data, self.payload, self.artifact, report,
                revision=self.revision, version=self.version, expected_sha256=self.digest,
                bootstrap_identity=identity,
            )
        self.assertEqual(plan(self.entry, host, True)["source/Main.brs"], self.entry)
        for data, report, identity in (
            (self.entry, host, False),
            (self.original, {**host, "compiled_main_sha256": sha256(self.original).hexdigest()}, True),
            (self.entry, {**host, "entry_transform": None}, True),
        ):
            with self.subTest(data=data, identity=identity), self.assertRaises(ValueError):
                plan(data, report, identity)

    def test_reconciles_projected_sources_against_an_exact_plan(self):
        from unittest.mock import patch
        from embedded_source_assembly import inventory_bytes, verify_projected_library

        files = {
            "manifest": b"major_version=2\nminor_version=0\nbuild_version=57\n",
            "components/LibraryRoot.xml": b"<fixture/>",
            "components/MainScene.brs": b"fixture script",
        }
        inventory = inventory_bytes(files)
        provider = {
            "xupertv-lib/src/manifest": inventory["manifest"]["sha256"],
            "xupertv-lib/src/components/LibraryRoot.xml":
                inventory["components/LibraryRoot.xml"]["sha256"],
        }
        plan = dict(scope="roku_embedded_source_assembly_simulation",
                    source_revision=self.revision, version=self.version,
                    planned_source_inventories={"xupertv-lib": inventory},
                    planned_library_provider_files=provider)
        with patch("embedded_source_assembly.runtime_entries", return_value=(None, [])), patch(
            "embedded_source_assembly.project_library_sources", return_value=files,
        ) as project:
            result = verify_projected_library(self.revision, plan)
            self.assertEqual(result["library_members"], 3)
            self.assertEqual(result["authorization"], "NOT_CONFERRED")
            self.assertEqual(result["runtime"], "NOT_RUN")
            project.assert_called_once_with(self.revision, [])
            for bad_plan in (
                {**plan, "source_revision": "2" * 40},
                {**plan, "version": "2.0.56"},
                {**plan, "planned_library_provider_files": {}},
                {**plan, "planned_source_inventories": {"xupertv-lib": {}}},
            ):
                with self.subTest(bad_plan=bad_plan), self.assertRaises(ValueError):
                    verify_projected_library(self.revision, bad_plan)
            changed = {**files, "components/MainScene.brs": b"fixture altered"}
            project.return_value = changed
            with self.assertRaisesRegex(ValueError, "inventory differs"):
                verify_projected_library(self.revision, plan)

    def test_compiles_only_verified_projection_and_cleans_workspace(self):
        import json
        from pathlib import Path
        from tempfile import TemporaryDirectory
        from types import SimpleNamespace
        from unittest.mock import patch
        from embedded_source_assembly import compile_projected_library

        receipt = {
            "scope": "bright_script_source_compile", "compile": "PASS",
            "compile_input_sha256": "a" * 64, "compile_input_files": 1,
            "package_generated": False, "staging_written": False,
            "deploy": False, "physical": "NOT_RUN",
        }
        comparison = {"library_members": 2, "authorization": "NOT_CONFERRED"}
        sources = {"manifest": b"fixture", "components/a.brs": b"sub Main()\nend sub\n"}
        staged = []

        def fake_compile(command, **kwargs):
            path = Path(command[command.index("--source") + 1])
            staged.append(path)
            self.assertEqual({file.relative_to(path).as_posix(): file.read_bytes()
                              for file in path.rglob("*") if file.is_file()}, sources)
            return SimpleNamespace(stdout=json.dumps(receipt).encode())

        with TemporaryDirectory() as directory:
            node = Path(directory) / "fixture-node"
            node.touch()
            with patch("embedded_source_assembly._verified_projected_library",
                       return_value=(comparison, sources)) as verify, patch(
                           "embedded_source_assembly.subprocess.run", side_effect=fake_compile,
                       ):
                report = compile_projected_library(self.revision, {}, node, Path(directory))
                verify.assert_called_once_with(self.revision, {})
                self.assertFalse(staged[0].exists())
                self.assertEqual(report["projected_compile"]["compile_input_files"], 1)
                self.assertEqual(report["authorization"], "NOT_CONFERRED")

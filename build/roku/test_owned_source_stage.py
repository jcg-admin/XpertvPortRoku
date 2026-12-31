"""Pruebas del árbol propio; no requieren originales ajenos ni ZIP."""

import builtins
import contextlib
import io
import tempfile
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path
from unittest.mock import patch

import prepare_sources as candidate


class ActiveHomeScreenLayoutTest(unittest.TestCase):
    def setUp(self):
        library = candidate.ROOT / candidate.LIB_ROOT
        self.source = library if library.is_dir() else candidate.ROOT / candidate.OWNED_CHANNEL

    def test_component_tree_owns_home_screen_and_catalog_state_components(self):
        source = self.source
        components = source / "components"
        home = components / "HomeScreen"
        for name in ("HomeScreen", "CodecProbeTask", "CatalogStateView", "PlaybackErrorDialog"):
            with self.subTest(component=name):
                folder = components / name if name in ("HomeScreen", "CatalogStateView") else home / name
                xml = folder / (name + ".xml")
                script = folder / (name + ".brs")
                self.assertEqual(list(components.rglob(name + ".xml")), [xml])
                self.assertEqual(list(components.rglob(name + ".brs")), [script])
                node = ET.parse(xml).getroot()
                self.assertEqual(node.get("name"), name)
                owned_script = "pkg:/" + script.relative_to(source).as_posix()
                self.assertIn(owned_script, [child.get("uri") for child in node.findall("script")])
                for child in node.findall("script"):
                    uri = child.get("uri")
                    self.assertTrue(uri.startswith("pkg:/"), uri)
                    self.assertTrue((source / uri.removeprefix("pkg:/")).is_file(), uri)


    def test_scene_loads_help_only_in_its_dialog_owner(self):
        components = self.source / "components"
        home = components / "HomeScreen"
        owners = {}
        for path in components.rglob("*.xml"):
            node = ET.parse(path).getroot()
            for script in node.findall("script"):
                uri = script.get("uri", "")
                if uri.endswith("/HelpContent.brs"):
                    owners.setdefault(node.get("name"), []).append(uri)
        dialog_path = home / "PlaybackErrorDialog" / "PlaybackErrorDialog.brs"
        self.assertIn("Help_Get(", dialog_path.read_text(encoding="utf-8"))
        help_uri = "pkg:/components/HomeScreen/PlaybackErrorDialog/HelpContent.brs"
        self.assertEqual(owners, {"PlaybackErrorDialog": [help_uri]})

    def test_root_scene_does_not_load_unused_device_flags(self):
        scene = self.source / candidate.scene_member({name for name in candidate.SCENE_XML_ALIASES if (self.source / name).is_file()})
        uris = [script.get("uri") for script in ET.parse(scene).getroot().findall("script")]
        self.assertNotIn("pkg:/source/DeviceFeatureFlags.brs", uris)


class OwnedSourceStageTest(unittest.TestCase):
    def setUp(self):
        self.revision = "0" * 40
        self.composed = None
        self.object_type = b"commit\n"
        self.resolved_revision = self.revision
        self.files = {
            "manifest": b"major_version=2\nminor_version=0\nbuild_version=56\nbs_const=CONST_DEBUG=false\n",
            "NOTICE.txt": b"Synthetic notice",
            "source/Main.brs": b"sub Main()\nend sub\n",
            "components/MainScene.xml": b"<component />",
            "components/Tasks/PortalRequestTask.xml": (
                b'<component name="PortalRequestTask" extends="Task"><script '
                b'uri="pkg:/components/Tasks/PortalRequestTask.brs" /></component>'),
            "components/Tasks/PortalRequestTask.brs": b"sub Main()\nend sub\n",
        }

    def git_tree(self, *args):
        if args == ("cat-file", "-t", self.revision):
            return self.object_type
        if args == ("rev-parse", "--verify", "--end-of-options", self.revision + "^{commit}"):
            return self.resolved_revision.encode("ascii") + b"\n"
        self.assertEqual(args, ("ls-tree", "-r", "-z", self.revision, "--", "xupertv-roku",
                                 "xupertv-app", "xupertv-lib"))
        modes = {"source/symlink.brs": b"120000"}
        paths = self.composed if self.composed is not None else {
            "xupertv-roku/" + name: data for name, data in self.files.items()
        }
        return b"".join(modes.get(path.split("/src/", 1)[-1].removeprefix("xupertv-roku/"), b"100644")
                        + b" blob 0\t" + path.encode() + b"\0" for path in paths)

    def read_blob(self, commit, name):
        self.assertEqual(commit, self.revision)
        if name == "build/roku-only/profiles/VideoBridgeFactory.brs":
            return b'function ReadVideoBridgeHost() as String\n    return ""\nend function\nfunction CreateVideoBridgeTask() as Dynamic\n    return invalid\nend function\n'
        if self.composed is not None:
            return self.composed[name]
        self.assertTrue(name.startswith("xupertv-roku/"))
        return self.files[name.removeprefix("xupertv-roku/")]

    def prepare(self, output, *, development=False, flat_replay=False):
        with patch.object(candidate, "git", self.git_tree), patch.object(candidate, "blob", self.read_blob):
            options = {"flat_replay": True} if flat_replay else {}
            return candidate.prepare_owned_stage(self.revision, output, development=development, **options)

    def use_composition(self):
        app, lib = "xupertv-app/src/", "xupertv-lib/src/"
        assets = ("images/icon_focus_hd.png", "images/icon_side_hd.png",
                  "images/splash_hd.jpg", "images/splash_fhd.jpg")
        self.composed = {}
        for path, raw in self.files.items():
            self.composed[(app if path in ("manifest", "NOTICE.txt", "source/Main.brs") else lib) + path] = raw
        self.composed.update({app + member: b"app artwork" for member in assets})
        self.composed[lib + "manifest"] = b"title=Library descriptor\n" + self.files["manifest"]
        return app, lib

    def test_composes_one_channel_without_staging_lib_descriptor_or_custody(self):
        app, lib = self.use_composition()
        self.composed[lib + "installer/publisher.py"] = b"custody only"
        self.composed[lib + "components/bridge/BridgeTask.brs"] = b"profile excluded"
        with tempfile.TemporaryDirectory() as tmp:
            output = Path(tmp) / "stage"
            proof = self.prepare(output)
            self.assertEqual((output / "manifest").read_bytes(), self.composed[app + "manifest"])
            self.assertEqual((output / "source/Main.brs").read_bytes(), self.composed[app + "source/Main.brs"])
            self.assertIn("components/Tasks/PortalRequestTask.xml", proof["files"])
            self.assertNotIn("installer/publisher.py", proof["files"])
            self.assertNotIn("components/bridge/BridgeTask.brs", proof["files"])
            self.assertEqual(proof["source_roots"], [app.rstrip("/"), lib.rstrip("/")])
            self.assertEqual(proof["version"], "2.0.56")
            self.assertFalse(proof["package_generated"])

    def test_development_keeps_authentic_factory_and_omits_the_descriptor(self):
        app, lib = self.use_composition()
        factory = "source/VideoBridgeFactory.brs"
        self.composed[lib + factory] = b'sub Marker()\nend sub\n'
        self.composed[lib + "components/bridge/BridgeTask.brs"] = b"development Bridge"
        self.composed[lib + "components/DebugScreen.brs"] = b"development debug"
        self.composed[lib + "components/DebugScreen.xml"] = b"<component />"
        self.composed[lib + "components/MainScene.xml"] = (
            b'<component><children><DebugScreen id="debugScreen"/></children></component>'
        )
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            developer = self.prepare(root / "developer", development=True)
            owned = self.prepare(root / "owned")
            self.assertEqual(developer["source_profile"], "development")
            self.assertNotIn("source_profile", owned)
            self.assertEqual((root / "developer" / factory).read_bytes(), self.composed[lib + factory])
            self.assertNotEqual((root / "owned" / factory).read_bytes(), self.composed[lib + factory])
            for name in ("components/DebugScreen.brs", "components/bridge/BridgeTask.brs"):
                self.assertIn(name, developer["files"])
                self.assertNotIn(name, owned["files"])
            self.assertIn(b"DebugScreen", (root / "developer/components/MainScene.xml").read_bytes())
            self.assertNotIn(b"DebugScreen", (root / "owned/components/MainScene.xml").read_bytes())
            self.assertEqual((root / "developer/manifest").read_bytes(), self.composed[app + "manifest"])
            self.assertFalse(developer["package_generated"])
            self.assertFalse(developer["network"])

    def test_owned_profile_omits_grouped_debug_component(self):
        app, lib = self.use_composition()
        factory = "source/VideoBridgeFactory.brs"
        self.composed[lib + factory] = b'sub Marker()\nend sub\n'
        self.composed[lib + "components/bridge/BridgeTask.brs"] = b"development Bridge"
        self.composed[lib + "components/DebugScreen/DebugScreen.brs"] = b"development debug"
        self.composed[lib + "components/DebugScreen/DebugScreen.xml"] = b"<component />"
        self.composed[lib + "components/MainScene.xml"] = (
            b'<component><children><DebugScreen id="debugScreen"/></children></component>'
        )
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            developer = self.prepare(root / "developer", development=True)
            owned = self.prepare(root / "owned")
            self.assertEqual(developer["source_profile"], "development")
            self.assertNotIn("source_profile", owned)
            self.assertEqual((root / "developer" / factory).read_bytes(), self.composed[lib + factory])
            self.assertNotEqual((root / "owned" / factory).read_bytes(), self.composed[lib + factory])
            for name in ("components/DebugScreen/DebugScreen.brs", "components/bridge/BridgeTask.brs"):
                self.assertIn(name, developer["files"])
                self.assertNotIn(name, owned["files"])
            self.assertIn(b"DebugScreen", (root / "developer/components/MainScene.xml").read_bytes())
            self.assertNotIn(b"DebugScreen", (root / "owned/components/MainScene.xml").read_bytes())
            self.assertEqual((root / "developer/manifest").read_bytes(), self.composed[app + "manifest"])
            self.assertFalse(developer["package_generated"])
            self.assertFalse(developer["network"])

    def test_single_root_mixed_roots_wrong_owner_and_skew_are_rejected(self):
        app, lib = self.use_composition()
        original = self.composed
        variants = (
            ("one-root", {name: raw for name, raw in original.items() if not name.startswith(lib)},
             "both composed source roots"),
            ("mixed", {**original, "xupertv-roku/manifest": self.files["manifest"]}, "Mixed"),
            ("main", {**{name: raw for name, raw in original.items() if name != app + "source/Main.brs"},
                      lib + "source/Main.brs": self.files["source/Main.brs"]}, "Incorrect composed source owner"),
            ("version", {**original, lib + "manifest": self.files["manifest"].replace(b"build_version=56", b"build_version=55")},
             "version differs"),
        )
        with tempfile.TemporaryDirectory() as tmp:
            for label, self.composed, expected in variants:
                with self.subTest(label=label), self.assertRaisesRegex(ValueError, expected):
                    self.prepare(Path(tmp) / label)

    def test_transitional_app_bootstrap_requires_the_exact_owned_pair(self):
        app, lib = self.use_composition()
        original = self.composed
        prefix = "components/BootstrapScene/BootstrapScene"
        xml, script = prefix + ".xml", prefix + ".brs"
        xml_bytes = b'<component name="BootstrapScene" extends="Scene"/>'
        script_bytes = b"sub Init()\nend sub\n"
        cases = (
            ("historic", {}, None),
            ("pair", {app + xml: xml_bytes, app + script: script_bytes}, None),
            ("xml-only", {app + xml: xml_bytes}, "Incomplete app bootstrap pair"),
            ("script-only", {app + script: script_bytes}, "Incomplete app bootstrap pair"),
            ("wrong-owner", {app + xml: xml_bytes, lib + script: script_bytes},
             "Incorrect composed source owner"),
            ("wrong-case", {app + xml.lower(): xml_bytes, app + script: script_bytes},
             "Incorrect composed source owner"),
            ("extra", {app + xml: xml_bytes, app + script: script_bytes,
                       app + "components/BootstrapScene/Extra.brs": script_bytes},
             "Incorrect composed source owner"),
        )
        with tempfile.TemporaryDirectory() as tmp:
            for development in (False, True):
                for label, additions, error in cases:
                    with self.subTest(development=development, scenario=label):
                        self.composed = {**original, **additions}
                        output = Path(tmp) / f"{development}-{label}"
                        if error is not None:
                            with self.assertRaisesRegex(ValueError, error):
                                self.prepare(output, development=development)
                            self.assertFalse(output.exists())
                            continue
                        report = self.prepare(output, development=development)
                        self.assertFalse(report["package_generated"])
                        if label == "pair" and development:
                            self.assertEqual((output / xml).read_bytes(), xml_bytes)
                            self.assertEqual((output / script).read_bytes(), script_bytes)
                        else:
                            self.assertTrue({xml, script}.isdisjoint(report["files"]))

    def test_flat_owned_rejects_embedded_entry_before_writing_any_member(self):
        app, _ = self.use_composition()
        self.composed[app + "source/Main.brs"] = b'    scene = screen.CreateScene("BootstrapScene")\n'
        prefix = app + "components/BootstrapScene/BootstrapScene"
        self.composed[prefix + ".xml"] = b'<component name="BootstrapScene" extends="Scene"/>'
        self.composed[prefix + ".brs"] = b"sub Init()\nend sub\n"
        with tempfile.TemporaryDirectory() as tmp:
            stage = Path(tmp)
            with patch.object(candidate, "git", self.git_tree), patch.object(candidate, "blob", self.read_blob):
                with self.assertRaisesRegex(ValueError, "Embedded BootstrapScene entry"):
                    candidate.stage_owned_sources(self.revision, stage)
            self.assertEqual(list(stage.iterdir()), [])
            proof = self.prepare(stage / "development", development=True)
            self.assertIn("components/BootstrapScene/BootstrapScene.xml", proof["files"])

    def test_development_flat_replay_projects_only_the_canonical_entry(self):
        app, lib = self.use_composition()
        original = b'sub Main()\r\n    scene = screen.CreateScene("BootstrapScene")\r\nend sub\r\n'
        projected = original.replace(b'"BootstrapScene"', b'"MainScene"')
        self.composed[app + "source/Main.brs"] = original
        prefix = app + "components/BootstrapScene/BootstrapScene"
        self.composed[prefix + ".xml"] = b'<component name="BootstrapScene" extends="Scene"/>'
        self.composed[prefix + ".brs"] = b"sub Init()\nend sub\n"
        self.composed[lib + "components/MainScene.xml"] = b'<component name="MainScene" extends="Scene"/>'
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            direct = self.prepare(root / "direct", development=True)
            replay = self.prepare(root / "replay", flat_replay=True)
            self.assertEqual((root / "direct/source/Main.brs").read_bytes(), original)
            self.assertEqual((root / "replay/source/Main.brs").read_bytes(), projected)
            self.assertEqual(self.composed[app + "source/Main.brs"], original)
            self.assertEqual(direct["source_profile"], "development")
            self.assertNotIn("entry_projection", direct)
            self.assertEqual(replay["source_profile"], "development-flat-replay")
            self.assertEqual(replay["entry_projection"], {
                "tracked_scene": "BootstrapScene", "staged_scene": "MainScene",
                "tracked_sha256": candidate.sha(original), "staged_sha256": candidate.sha(projected),
            })
            self.assertEqual({name for name in direct["files"] if direct["files"][name] != replay["files"][name]},
                             {"source/Main.brs"})
            for bad_input in (
                original + original, original.replace(b"BootstrapScene", b"MainScene"),
                original.replace(b"scene =", b"other ="),
                original.replace(b"CreateScene", b"createScene"),
                original + b"\xff",
            ):
                self.composed[app + "source/Main.brs"] = bad_input
                with self.subTest(bad_input=bad_input), self.assertRaisesRegex(ValueError, "canonical BootstrapScene"):
                    self.prepare(root / "invalid", flat_replay=True)
                self.assertFalse((root / "invalid").exists())
            self.composed[app + "source/Main.brs"] = original
            self.composed[lib + "components/MainScene.xml"] = b'<component name="MainScene" extends="Group"/>'
            with self.assertRaisesRegex(ValueError, "legacy MainScene Scene"):
                self.prepare(root / "wrong-scene", flat_replay=True)
            self.assertFalse((root / "wrong-scene").exists())

    def test_both_profiles_require_matching_library_manifest(self):
        app, lib = self.use_composition()
        original = self.composed
        descriptor = lib + "manifest"
        candidates = (
            ("missing", {name: raw for name, raw in original.items() if name != descriptor},
             "Missing composed library manifest"),
            ("skewed", {**original, descriptor: original[descriptor].replace(b"build_version=56", b"build_version=55")},
             "version differs"),
            ("matching", original, None),
        )
        with tempfile.TemporaryDirectory() as tmp:
            for development in (False, True):
                for label, self.composed, expected_error in candidates:
                    with self.subTest(development=development, descriptor=label):
                        output = Path(tmp) / f"{development}-{label}"
                        if expected_error:
                            with self.assertRaisesRegex(ValueError, expected_error):
                                self.prepare(output, development=development)
                            self.assertFalse(output.exists())
                        else:
                            proof = self.prepare(output, development=development)
                            self.assertEqual(proof["version"], "2.0.56")
                            self.assertEqual((output / "manifest").read_bytes(),
                                             original[app + "manifest"])
                            self.assertEqual(list(output.rglob("manifest")), [output / "manifest"])

    def test_portable_identity_rejects_casefold_path_and_nonregular_source(self):
        app, lib = self.use_composition()
        original = self.composed
        with tempfile.TemporaryDirectory() as tmp:
            for label, rel in (
                ("directory-case", "components/tasks/Extra.brs"),
                ("file-case", "source/main.brs"),
                ("different-kind", "source/symlink.brs"),
            ):
                self.composed = {**original, lib + rel: b"not a new portable member"}
                with self.subTest(label=label), self.assertRaisesRegex(ValueError, "Unsafe|overlap|owner"):
                    self.prepare(Path(tmp) / label)

    def test_composed_scene_ignores_host_text_newline_translation(self):
        scene_name = "components/MainScene.xml"
        self.files[scene_name] = (
            '<component name="Inicio">\r\n<children>\r\n'
            '<Label text="Películas" />\r\n'
            '<DebugScreen id="debugScreen" />\r\n'
            '</children>\r\n</component>'
        ).encode("utf-8")

        def windows_text_open(file, mode, **kwargs):
            if mode == "w":
                kwargs.setdefault("newline", "\r\n")
            return builtins.open(file, mode, **kwargs)

        with tempfile.TemporaryDirectory() as tmp:
            stage = Path(tmp)
            portable = self.prepare(stage / "portable")
            with patch.object(candidate.ET, "open", windows_text_open, create=True):
                translated = self.prepare(stage / "translated")
            standard = (stage / "portable" / scene_name).read_bytes()
            actual = (stage / "translated" / scene_name).read_bytes()
            self.assertIn(b"<?xml version='1.0' encoding='utf-8'?>\n", standard)
            self.assertIn("Películas".encode("utf-8"), actual)
            self.assertNotIn(b"DebugScreen", actual)
            self.assertNotIn(b"\r", actual)
            self.assertEqual(actual, standard)
            self.assertEqual(translated["files"][scene_name], portable["files"][scene_name])

    def test_stage_only_reads_product_runtime_from_git(self):
        expected = set(self.files)
        self.files.update({
            "installer/publicar_ota.py": b"do not stage",
            "components/Tasks/BridgeTask.brs": b"do not stage",
            "rsc/intro.mp3": b"do not stage",
        })
        with tempfile.TemporaryDirectory() as tmp:
            output = Path(tmp) / "stage"
            proof = self.prepare(output)
            self.assertEqual(set(proof["files"]), expected)
            self.assertEqual((output / "NOTICE.txt").read_bytes(), self.files["NOTICE.txt"])
            self.assertFalse(proof["package_generated"])
            self.assertFalse(list(Path(tmp).rglob("*.zip")))

    def test_own_manifest_accepts_the_next_release_and_rejects_duplicates(self):
        manifest = b"major_version=2\nminor_version=0\nbuild_version=57\nbs_const=CONST_DEBUG=false\n"
        self.files["manifest"] = manifest
        with tempfile.TemporaryDirectory() as tmp:
            stage = Path(tmp) / "new"
            proof = self.prepare(stage)
            self.assertEqual(proof["version"], "2.0.57")
            self.assertEqual((stage / "manifest").read_bytes(), manifest)
            for invalid in (manifest + b"minor_version=0\n", manifest.replace(b"=57", b"=057")):
                self.files["manifest"] = invalid
                with self.subTest(invalid=invalid), self.assertRaisesRegex(ValueError, "version"):
                    self.prepare(Path(tmp) / "invalid")

    def test_owned_gate_rejects_legacy_ota_runtime_dependencies(self):
        literals = (
            b"hgarpersonal-ops/XpertvPortRoku",
            b"ota_path",
            b"ota_gen",
            b"cachefs:/4d91_ota.dat",
            b"tmp:/4d91_ota.dat",
        )
        with tempfile.TemporaryDirectory() as tmp:
            for token in literals:
                with self.subTest(token=token):
                    self.files["source/Main.brs"] = b'sub Main()\n    value = "' + token + b'"\nend sub'
                    with self.assertRaisesRegex(ValueError, "Legacy OTA dependency"):
                        self.prepare(Path(tmp) / token.hex())
                    self.assertFalse((Path(tmp) / token.hex()).exists())

    def test_unchanged_gate_blocks_bridge_constructor(self):
        self.files["source/Main.brs"] = b'CreateObject("roSGNode", "BridgeTask")'
        with tempfile.TemporaryDirectory() as tmp:
            output = Path(tmp) / "stage"
            with self.assertRaisesRegex(ValueError, "Prohibited task constructor"):
                self.prepare(output)
            self.assertFalse(output.exists())

    def test_owned_profile_requires_its_exact_entrypoint_case(self):
        self.files["source/main.brs"] = self.files["source/Main.brs"]
        with tempfile.TemporaryDirectory() as tmp:
            with self.assertRaisesRegex(ValueError, "Ambiguous sideload entrypoint"):
                self.prepare(Path(tmp) / "stage")

    def test_owned_loopback_admits_only_the_exact_live_proxy_expression(self):
        path = "components/VideoPlayer.brs"
        exact = b'    url = "http://127.0.0.1:" + PROXY_PORT().ToStr() + "/live.m3u8"'
        self.files[path] = b"sub Play()\n" + exact + b"\nend sub\n"
        with tempfile.TemporaryDirectory() as tmp:
            self.prepare(Path(tmp) / "allowed")
            self.files[path] += b'other = "http://127.0.0.1:4321/unadmitted"\n'
            with self.assertRaisesRegex(ValueError, "Private literal"):
                self.prepare(Path(tmp) / "denied")

    def test_owned_loopback_follows_the_unique_manifest_transport_site(self):
        current = "components/LiveManifestTransport.brs"
        old = "components/VideoPlayer.brs"
        exact = b'    url = "http://127.0.0.1:" + PROXY_PORT().ToStr() + "/live.m3u8"'
        valid = b"sub Play()\n" + exact + b"\nend sub\n"
        self.files[current] = valid
        with tempfile.TemporaryDirectory() as tmp:
            stage = Path(tmp)
            self.prepare(stage / "moved")
            for label, extra, overrides in (
                ("second-site", old, {old: valid}),
                ("other-file", "components/Other.brs", {"components/Other.brs": valid}),
                ("same-site-twice", current, {current: valid + exact + b"\n"}),
                ("different-path", current, {current: valid.replace(b"live.m3u8", b"other.m3u8")}),
                ("additional-loopback", current, {
                    current: valid + b'    backup = "http://127.0.0.1:9000/live.m3u8"\n',
                }),
            ):
                with self.subTest(label=label):
                    original = dict(self.files)
                    self.files.update(overrides)
                    try:
                        with self.assertRaisesRegex(ValueError, f"Private literal in {extra}"):
                            self.prepare(stage / label)
                        self.assertFalse((stage / label).exists())
                    finally:
                        self.files = original

    def test_unexpected_debug_node_is_an_explicit_composition_failure(self):
        self.files["components/MainScene.xml"] = (
            b'<component><children><DebugScreen id="requiredDebug" /></children></component>'
        )
        with tempfile.TemporaryDirectory() as tmp:
            output = Path(tmp) / "stage"
            with self.assertRaisesRegex(ValueError, "Unexpected diagnostic scene composition"):
                self.prepare(output)
            self.assertFalse(output.exists())

    def test_owned_composition_disables_bridge_and_omits_debug_node(self):
        self.files["source/VideoBridgeFactory.brs"] = b'CreateObject("roSGNode", "BridgeTask")'
        self.files["components/MainScene.xml"] = (
            b'<component><children><DebugScreen id="debugScreen" visible="false" />'
            b'<SettingsScreen id="settingsScreen" /></children></component>'
        )
        with tempfile.TemporaryDirectory() as tmp:
            output = Path(tmp) / "stage"
            self.prepare(output)
            scene = (output / "components/MainScene.xml").read_text()
            self.assertNotIn("<DebugScreen", scene)
            self.assertIn("<SettingsScreen", scene)
            factory = (output / "source/VideoBridgeFactory.brs").read_text()
            self.assertIn("return invalid", factory)
            self.assertNotIn("CreateObject", factory)
            self.assertIn("CreateObject", self.files["source/VideoBridgeFactory.brs"].decode())

    def test_colocated_bridge_is_disabled_only_in_owned_projection(self):
        factory = "components/VideoPlayer/bridge/VideoBridgeFactory.brs"
        task = "components/VideoPlayer/bridge/BridgeTask"
        self.files[factory] = b'CreateObject("roSGNode", "BridgeTask")'
        for suffix in (".brs", ".xml"):
            self.files[task + suffix] = b"development Bridge"
        self.files["components/VideoPlayer/VideoPlayer.xml"] = (
            f'<component><script uri="pkg:/{factory}"/></component>'.encode()
        )
        with tempfile.TemporaryDirectory() as tmp:
            output = Path(tmp) / "owned"
            owned = self.prepare(output)
            self.assertIn(b"return invalid", (output / factory).read_bytes())
            self.assertNotIn(task + ".brs", owned["files"])
            self.assertNotIn(task + ".xml", owned["files"])
            output = Path(tmp) / "development"
            development = self.prepare(output, development=True)
            self.assertEqual((output / factory).read_bytes(), self.files[factory])
            self.assertTrue({task + suffix for suffix in (".brs", ".xml")} <= development["files"].keys())

    def test_ambiguous_bridge_owners_fail_before_profile_omits_anything(self):
        variants = (
            ("factory", {"source/VideoBridgeFactory.brs": b"old",
                         "components/VideoPlayer/bridge/VideoBridgeFactory.brs": b"new"}),
            ("task", {"components/bridge/BridgeTask.brs": b"old",
                      "components/VideoPlayer/bridge/BridgeTask.xml": b"new"}),
            ("casing", {"components/VideoPlayer/bridge/bridgetask.xml": b"wrong"}),
        )
        original = dict(self.files)
        with tempfile.TemporaryDirectory() as tmp:
            for label, paths in variants:
                self.files = {**original, **paths}
                for development in (False, True):
                    with self.subTest(label=label, development=development):
                        output = Path(tmp) / f"{label}-{development}"
                        with self.assertRaisesRegex(ValueError, "Ambiguous or misplaced Bridge"):
                            self.prepare(output, development=development)
                        self.assertFalse(output.exists())

    def test_transport_must_be_the_owned_task_component(self):
        path = "components/Tasks/PortalRequestTask.xml"
        self.files[path] = self.files[path].replace(b'extends="Task"', b'extends="Group"')
        with tempfile.TemporaryDirectory() as tmp:
            with self.assertRaisesRegex(ValueError, "Invalid owned product transport"):
                self.prepare(Path(tmp) / "stage")

    def test_video_component_preserves_only_the_existing_loopback_sites(self):
        transport = "components/VideoPlayer/hls/LiveManifestTransport.brs"
        proxy = "components/VideoPlayer/audio/TsAudioProxy.brs"
        self.files[transport] = b'    url = "http://127.0.0.1:" + PROXY_PORT().ToStr() + "/live.m3u8"'
        self.files[proxy] = b'address = "127.0.0.1"'
        with tempfile.TemporaryDirectory() as tmp:
            proof = self.prepare(Path(tmp) / "current")
            self.assertIn(transport, proof["files"])
            self.assertIn(proxy, proof["files"])
            historical = "components/LiveManifestTransport.brs"
            self.files[historical] = self.files[transport]
            with self.assertRaisesRegex(ValueError, "Private literal"):
                self.prepare(Path(tmp) / "duplicate")
            del self.files[historical]
            self.files[transport] += b'\nbackup = "http://127.0.0.1:9000/live.m3u8"'
            with self.assertRaisesRegex(ValueError, "Private literal"):
                self.prepare(Path(tmp) / "unexpected")

    def move_fixture_transport(self, new="components/portal/PortalRequestTask"):
        old = "components/Tasks/PortalRequestTask"
        for suffix in (".brs", ".xml"):
            self.files[new + suffix] = self.files.pop(old + suffix).replace(
                old.encode(), new.encode())

    def test_functional_layout_stages_portal_and_excludes_bridge(self):
        self.move_fixture_transport()
        for suffix in (".brs", ".xml"):
            self.files["components/bridge/BridgeTask" + suffix] = b"excluded"
        self.files["components/playback/audio/TsAudioProxy.brs"] = b'address = "127.0.0.1"'
        with tempfile.TemporaryDirectory() as tmp:
            report = self.prepare(Path(tmp) / "stage")
        self.assertIn("components/portal/PortalRequestTask.xml", report["files"])
        self.assertIn("components/playback/audio/TsAudioProxy.brs", report["files"])
        self.assertFalse(any(name.startswith("components/bridge/") for name in report["files"]))
        self.assertFalse(report["package_generated"])

    def test_current_portal_service_transport_stages(self):
        new = "components/PortalService/PortalRequestTask"
        self.move_fixture_transport(new)
        with tempfile.TemporaryDirectory() as tmp:
            report = self.prepare(Path(tmp) / "stage")
            self.assertIn(new + ".xml", report["files"])
            self.assertIn(new + ".brs", report["files"])
            self.files["components/portal/PortalRequestTask.brs"] = self.files[new + ".brs"]
            with self.assertRaisesRegex(ValueError, "Ambiguous owned product transport"):
                self.prepare(Path(tmp) / "duplicate")

    def test_mixed_or_duplicate_transport_paths_are_rejected(self):
        old = "components/Tasks/PortalRequestTask"
        new = "components/portal/PortalRequestTask"
        historical = {old + ext: self.files[old + ext] for ext in (".brs", ".xml")}
        self.move_fixture_transport()
        with tempfile.TemporaryDirectory() as tmp:
            self.files[old + ".brs"] = historical[old + ".brs"]
            with self.assertRaisesRegex(ValueError, "Ambiguous owned product transport"):
                self.prepare(Path(tmp) / "mixed")
            self.files.update(historical)
            with self.assertRaisesRegex(ValueError, "Ambiguous owned product transport"):
                self.prepare(Path(tmp) / "duplicate")
        self.assertIn(new + ".xml", self.files)

    def invoke_cli(self, output, proof):
        args = ["prepare_sources.py", "--revision", self.revision, "--proof", str(proof), str(output)]
        with patch("sys.argv", args), patch.object(candidate, "git", self.git_tree), \
             patch.object(candidate, "blob", self.read_blob):
            return candidate.main()

    def test_source_cli_rejects_noncommit_objects_before_writing(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp).resolve()
            for kind in (b"tree\n", b"blob\n", b"tag\n"):
                with self.subTest(kind=kind):
                    self.object_type = kind
                    proof = root / "receipt.json"
                    output = root / "stage"
                    errors = io.StringIO()
                    with contextlib.redirect_stderr(errors), self.assertRaises(SystemExit) as failed:
                        self.invoke_cli(output, proof)
                    self.assertEqual(failed.exception.code, 2)
                    self.assertIn("Expected the exact local Git commit", errors.getvalue())
                    self.assertFalse(proof.exists())
                    self.assertFalse(output.exists())

    def test_source_cli_rejects_a_different_resolved_commit(self):
        self.resolved_revision = "a" * 40
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp).resolve()
            errors = io.StringIO()
            with contextlib.redirect_stderr(errors), self.assertRaises(SystemExit) as failed:
                self.invoke_cli(root / "stage", root / "receipt.json")
            self.assertEqual(failed.exception.code, 2)
            self.assertIn("Expected the exact local Git commit", errors.getvalue())
            self.assertFalse(list(root.iterdir()))

    def test_existing_proof_is_not_overwritten_or_staged(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp).resolve()
            proof = root / "receipt.json"
            proof.write_bytes(b"existing receipt")
            caught = False
            try:
                self.invoke_cli(root / "stage", proof)
            except SystemExit as error:
                caught = error.code == 2
            self.assertTrue(caught)
            self.assertEqual(proof.read_bytes(), b"existing receipt")
            self.assertFalse((root / "stage").exists())

    def test_proof_cannot_be_a_member_of_staged_sources(self):
        with tempfile.TemporaryDirectory() as tmp:
            output = Path(tmp).resolve() / "stage"
            for proof in (output, output / "untracked-receipt.json"):
                with self.subTest(proof=proof.name):
                    caught = False
                    try:
                        self.invoke_cli(output, proof)
                    except (SystemExit, OSError) as error:
                        caught = isinstance(error, SystemExit) and error.code == 2
                    self.assertTrue(caught)
                    self.assertFalse(output.exists())

    def test_failed_stage_removes_its_proof_reservation(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp).resolve()
            proof = root / "receipt.json"
            self.files["source/Main.brs"] = b'CreateObject("roSGNode", "BridgeTask")'
            with self.assertRaisesRegex(ValueError, "Prohibited task constructor"):
                self.invoke_cli(root / "stage", proof)
            self.assertFalse(proof.exists())
            self.assertFalse((root / "stage").exists())

    def test_help_advertises_only_source_staging(self):
        stdout = io.StringIO()
        with patch("sys.argv", ["prepare_sources.py", "--help"]), contextlib.redirect_stdout(stdout):
            with self.assertRaises(SystemExit) as stopped:
                candidate.main()
        self.assertEqual(stopped.exception.code, 0)
        help_text = stdout.getvalue()
        self.assertIn("--profile {owned-roku,development", help_text)
        self.assertNotIn("--authorization", help_text)
        self.assertNotIn("--bsc", help_text)
        self.assertNotIn("0006", help_text)

    def test_unsafe_git_member_is_rejected(self):
        self.files["source/symlink.brs"] = b"synthetic target"
        with tempfile.TemporaryDirectory() as tmp:
            with self.assertRaisesRegex(ValueError, "Unsafe or duplicate Git member"):
                self.prepare(Path(tmp) / "stage")


if __name__ == "__main__":
    unittest.main()

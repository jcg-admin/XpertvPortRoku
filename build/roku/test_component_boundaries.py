"""Verifica dependencias SceneGraph contra objetos Git de prueba."""

import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import prepare_sources
from verify_component_boundaries import verify_component_boundaries


class ComponentBoundaryTest(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory(prefix="xpr-component-boundaries-")
        self.addCleanup(work.cleanup)
        self.root = Path(work.name)
        env = patch.object(prepare_sources, "ROOT", self.root)
        env.start()
        self.addCleanup(env.stop)
        self.git("init", "-q")
        self.write("xupertv-app/src/source/Main.brs", b"sub Main()\nend sub")
        self.write("xupertv-app/src/images/splash_hd.jpg", b"Synthetic splash")
        self.write("xupertv-lib/src/images/jglcustoms_logo.png", b"Synthetic library logo")
        self.xml("xupertv-app/src/components/BootstrapScene.xml", "BootstrapScene", "Scene",
                 "pkg:/source/Main.brs")
        self.player = "xupertv-lib/src/components/VideoPlayer/VideoPlayer.xml"
        self.bridge = "components/VideoPlayer/bridge/"
        self.factory = self.bridge + "VideoBridgeFactory.brs"
        self.task = self.bridge + "BridgeTask.brs"
        self.task_xml = "xupertv-lib/src/" + self.bridge + "BridgeTask.xml"
        for member in (self.factory, self.task):
            self.write("xupertv-lib/src/" + member, b"sub Init()\nend sub")
        self.xml(self.player, "VideoPlayer", "Group", "pkg:/" + self.factory)
        self.xml(self.task_xml, "BridgeTask", "Task", "pkg:/" + self.task)
        self.write("xupertv-lib/src/components/SetupScreen.xml",
                   b'<component name="SetupScreen" extends="Group"><children>'
                   b'<Poster uri="pkg:/images/jglcustoms_logo.png"/></children></component>')
        self.catalog = "components/CatalogStateView/CatalogStateView"
        self.catalog_xml = "xupertv-lib/src/" + self.catalog + ".xml"
        self.write("xupertv-lib/src/" + self.catalog + ".brs", b"sub PresentCatalogState(model as Object)\nend sub")
        self.xml(self.catalog_xml, "CatalogStateView", "Group", "pkg:/" + self.catalog + ".brs")
        for name in ("FocusFrame", "LoadingIndicator", "DebugScreen"):
            path = f"components/{name}/{name}"
            self.write("xupertv-lib/src/" + path + ".brs", b"sub Init()\nend sub")
            self.xml("xupertv-lib/src/" + path + ".xml", name, "Group", "pkg:/" + path + ".brs")
        self.portal = "components/PortalService/"
        self.portal_private = ["PortalRequestTask", "PortalResponsePolicy",
                               "PortalAttemptBudget", "PortalRequestCandidates"]
        self.portal_shared = [self.portal + name + ".brs" for name in ("PortalApi", "PortalRouting")]
        self.portal_shared += ["source/PortalService/" + name + ".brs" for name in (
            "PortalSessionState", "PortalIdentityHelpers"
        )]
        for member in self.portal_shared + [self.portal + name + ".brs" for name in self.portal_private]:
            self.write("xupertv-lib/src/" + member, b"sub Init()\nend sub")
        self.xml("xupertv-lib/src/" + self.portal + "PortalRequestTask.xml",
                 "PortalRequestTask", "Task",
                 *("pkg:/" + self.portal + name + ".brs" for name in self.portal_private))
        self.settings = "components/SettingsScreen/"
        self.settings_xml = self.settings + "SettingsScreen.xml"
        self.settings_parts = [self.settings + name + ".brs" for name in (
            "SettingsScreen", "SettingsCodecPresentation", "SettingsOptionNavigation",
            "SettingsStoragePresentation")]
        for member in self.settings_parts:
            self.write("xupertv-lib/src/" + member, b"sub Init()\nend sub")
        self.xml("xupertv-lib/src/" + self.settings_xml, "SettingsScreen", "Group",
                 *("pkg:/" + member for member in self.settings_parts))
        self.scene = "components/MainScene/"
        self.scene_xml = self.scene + "MainScene.xml"
        self.scene_helpers = [self.scene + name + ".brs" for name in (
            "MainScene", "PortalRetrySchedule", "SceneOverlayNavigation")]
        for member in self.scene_helpers:
            self.write("xupertv-lib/src/" + member, b"sub Init()\nend sub")
        for path, name, base in ((self.scene_xml, "MainScene", "Scene"),
                                 ("components/LibraryRoot.xml", "LibraryRoot", "Group")):
            self.xml("xupertv-lib/src/" + path, name, base,
                     *("pkg:/" + member for member in self.scene_helpers))
        self.search_script = "components/SearchScreen/SearchScreen.brs"
        self.search_xml = "components/SearchScreen/SearchScreen.xml"
        self.search_adapter = "components/HomeScreen/SearchRequestOwnerAdapter.brs"
        self.search_request_script = "components/SearchScreen/SearchRequestOwner.brs"
        self.search_request_xml = "components/SearchScreen/SearchRequestOwner.xml"
        for member in (self.search_script, self.search_request_script, self.search_adapter):
            self.write("xupertv-lib/src/" + member, b"sub Init()\nend sub")
        self.xml("xupertv-lib/src/" + self.search_xml, "SearchScreen", "Group",
                 "pkg:/" + self.search_script)
        self.xml("xupertv-lib/src/" + self.search_request_xml, "SearchRequestOwner", "Group",
                 "pkg:/" + self.search_request_script)
        self.xml("xupertv-lib/src/components/HomeScreen/HomeScreen.xml", "HomeScreen", "Group",
                 "pkg:/" + self.search_adapter)
        search_home = "xupertv-lib/src/components/HomeScreen/HomeScreen.xml"
        self.write(search_home, (self.root / search_home).read_text().replace("</component>", '<children><SearchScreen id="searchScreen"/></children></component>').encode())
        self.live_script = "components/LiveScreen/LiveScreen.brs"
        self.live_xml = "components/LiveScreen/LiveScreen.xml"
        self.live_adapter = "components/HomeScreen/LivePreviewOwnerAdapter.brs"
        for member in (self.live_script, self.live_adapter):
            self.write("xupertv-lib/src/" + member, b"sub Init()\nend sub")
        self.xml("xupertv-lib/src/" + self.live_xml, "LiveScreen", "Group",
                 "pkg:/" + self.live_script)
        home_path = "xupertv-lib/src/components/HomeScreen/HomeScreen.xml"
        home_raw = (self.root / home_path).read_text()
        self.write(home_path, home_raw.replace("</component>", f'<script uri="pkg:/{self.live_adapter}"/><children><LiveScreen id="liveScreen" /></children></component>').encode())
        self.detail_xml = "components/VodDetailScreen/VodDetailScreen.xml"
        self.detail_script = "components/VodDetailScreen/VodDetailScreen.brs"
        self.detail_adapter = "components/HomeScreen/VodDetailRequestOwnerAdapter.brs"
        for member in (self.detail_script, self.detail_adapter):
            self.write("xupertv-lib/src/" + member, b"sub Init()\nend sub")
        self.xml("xupertv-lib/src/" + self.detail_xml, "VodDetailScreen", "Group",
                 "pkg:/" + self.detail_script)
        home_raw = (self.root / home_path).read_text()
        self.write(home_path, home_raw.replace("</component>", f'<script uri="pkg:/{self.detail_adapter}"/></component>').encode())
        self.catalog_page_xml = "components/CatalogScreen/CatalogScreen.xml"
        self.catalog_page_script = "components/CatalogScreen/CatalogScreen.brs"
        self.catalog_page_adapter = "components/HomeScreen/VodPageRequestOwnerAdapter.brs"
        for member in (self.catalog_page_script, self.catalog_page_adapter):
            self.write("xupertv-lib/src/" + member, b"sub Init()\nend sub")
        self.xml("xupertv-lib/src/" + self.catalog_page_xml, "CatalogScreen", "Group",
                 "pkg:/" + self.catalog_page_script)
        home_raw = (self.root / home_path).read_text()
        self.write(home_path, home_raw.replace("</component>", f'<script uri="pkg:/{self.catalog_page_adapter}"/></component>').encode())
        self.install_watch_fixture()
        self.head = self.commit("Create fixture layout")

    def install_watch_fixture(self):
        self.watch_context = "source/WatchPersistence/WatchPersistenceContext.brs"
        self.watch_store = "source/WatchPersistence/WatchProgressStore.brs"
        for member in (self.watch_context, self.watch_store):
            self.write("xupertv-lib/src/" + member, b"sub Init()\nend sub")
        components = [
            (self.player, "VideoPlayer", True),
            ("xupertv-lib/src/" + self.catalog_page_xml, "CatalogScreen", False),
            ("xupertv-lib/src/" + self.detail_xml, "VodDetailScreen", False),
            ("xupertv-lib/src/" + self.live_xml, "LiveScreen", False),
            ("xupertv-lib/src/" + self.search_request_xml, "SearchRequestOwner", False),
            ("xupertv-lib/src/" + self.settings_xml, "SettingsScreen", False),
            ("xupertv-lib/src/components/HomeScreen/HomeScreen.xml", "HomeScreen", True),
            ("xupertv-lib/src/" + self.scene_xml, "MainScene", False),
            ("xupertv-lib/src/components/LibraryRoot.xml", "LibraryRoot", False),
        ]
        for path, name, progress in components:
            full = self.root / path
            if not full.exists():
                self.xml(path, name, "Group")
            raw = full.read_text()
            additions = f'<script uri="pkg:/{self.watch_context}"/>'
            if progress:
                additions += f'<script uri="pkg:/{self.watch_store}"/>'
            self.write(path, raw.replace("</component>", additions + "</component>").encode())

    def test_catalog_owner_is_exclusive(self):
        self.assertEqual(verify_component_boundaries(self.head)["catalog_screen_boundary"], "PASS")
        self.xml("xupertv-lib/src/components/Unrelated.xml", "Unrelated", "Group",
                 "pkg:/" + self.catalog_page_script)
        with self.assertRaisesRegex(ValueError, "CatalogScreen.*consumer"):
            verify_component_boundaries(self.commit("Borrow catalog owner script"))

    def test_catalog_adapter_is_private_to_home(self):
        self.xml("xupertv-lib/src/components/Unrelated.xml", "Unrelated", "Group",
                 "pkg:/" + self.catalog_page_adapter)
        with self.assertRaisesRegex(ValueError, "CatalogScreen.*consumer"):
            verify_component_boundaries(self.commit("Borrow catalog owner adapter"))

    def test_detail_owner_is_exclusive(self):
        self.assertEqual(verify_component_boundaries(self.head)["vod_detail_screen_boundary"], "PASS")
        self.xml("xupertv-lib/src/components/Unrelated.xml", "Unrelated", "Group",
                 "pkg:/" + self.detail_script)
        with self.assertRaisesRegex(ValueError, "VodDetailScreen.*consumer"):
            verify_component_boundaries(self.commit("Borrow detail owner script"))

    def test_detail_adapter_is_private_to_home(self):
        self.xml("xupertv-lib/src/components/Unrelated.xml", "Unrelated", "Group",
                 "pkg:/" + self.detail_adapter)
        with self.assertRaisesRegex(ValueError, "VodDetailScreen.*consumer"):
            verify_component_boundaries(self.commit("Borrow detail owner adapter"))

    def test_live_owner_is_exclusive(self):
        self.assertEqual(verify_component_boundaries(self.head)["live_screen_boundary"], "PASS")
        self.xml("xupertv-lib/src/components/Unrelated.xml", "Unrelated", "Group",
                 "pkg:/" + self.live_script)
        with self.assertRaisesRegex(ValueError, "LiveScreen.*consumer"):
            verify_component_boundaries(self.commit("Borrow LiveScreen script"))

    def test_live_adapter_is_private_to_home(self):
        self.xml("xupertv-lib/src/components/Unrelated.xml", "Unrelated", "Group",
                 "pkg:/" + self.live_adapter)
        with self.assertRaisesRegex(ValueError, "LiveScreen.*consumer"):
            verify_component_boundaries(self.commit("Borrow LiveScreen adapter"))

    def test_search_transport_owner_is_exclusive(self):
        self.assertEqual(verify_component_boundaries(self.head)["search_screen_boundary"], "PASS")
        self.xml("xupertv-lib/src/components/Unrelated.xml", "Unrelated", "Group",
                 "pkg:/" + self.search_request_script)
        with self.assertRaisesRegex(ValueError, "SearchScreen.*consumer"):
            verify_component_boundaries(self.commit("Borrow search transport script"))

    def test_search_visual_owner_is_exclusive(self):
        self.xml("xupertv-lib/src/components/Unrelated.xml", "Unrelated", "Group",
                 "pkg:/" + self.search_script)
        with self.assertRaisesRegex(ValueError, "SearchScreen.*consumer"):
            verify_component_boundaries(self.commit("Borrow search view script"))

    def test_search_visual_owner_is_declared_once(self):
        home = "xupertv-lib/src/components/HomeScreen/HomeScreen.xml"
        raw = (self.root / home).read_text()
        self.write(home, raw.replace('<SearchScreen id="searchScreen"/>', '').encode())
        with self.assertRaisesRegex(ValueError, "SearchScreen.*declaration"):
            verify_component_boundaries(self.commit("Remove search visual owner"))

    def test_search_adapter_is_private_to_home(self):
        self.xml("xupertv-lib/src/components/Unrelated.xml", "Unrelated", "Group",
                 "pkg:/" + self.search_adapter)
        with self.assertRaisesRegex(ValueError, "SearchScreen.*consumer"):
            verify_component_boundaries(self.commit("Borrow Home search adapter"))

    def test_watch_persistence_rejects_obsolete_or_private_paths(self):
        self.assertEqual(verify_component_boundaries(self.head)["watch_persistence_boundary"], "PASS")
        self.write("xupertv-lib/src/source/WatchPersistenceContext.brs", b"duplicated context")
        with self.assertRaisesRegex(ValueError, "WatchPersistence"):
            verify_component_boundaries(self.commit("Restore dispersed persistence context"))
        (self.root / "xupertv-lib/src/source/WatchPersistenceContext.brs").unlink()
        (self.root / ("xupertv-lib/src/" + self.watch_store)).unlink()
        with self.assertRaisesRegex(ValueError, "WatchPersistence"):
            verify_component_boundaries(self.commit("Remove persistence store"))

    def test_watch_persistence_rejects_unexpected_consumer(self):
        self.xml("xupertv-lib/src/components/Unrelated.xml", "Unrelated", "Group",
                 "pkg:/" + self.watch_context)
        with self.assertRaisesRegex(ValueError, "WatchPersistence.*consumer"):
            verify_component_boundaries(self.commit("Borrow persistence from unrelated component"))

    def test_watch_persistence_requires_shared_explicit_imports(self):
        self.xml(self.player, "VideoPlayer", "Group", "pkg:/" + self.factory,
                 "pkg:/" + self.watch_store)
        with self.assertRaisesRegex(ValueError, "WatchPersistence.*consumer"):
            verify_component_boundaries(self.commit("Remove persistence context import"))

    def git(self, *args):
        return subprocess.check_output(
            ["git", "-c", "user.name=Fixture", "-c", "user.email=fixture@example.invalid",
             "-c", "core.hooksPath=/dev/null", *args], cwd=self.root, text=True,
            stderr=subprocess.PIPE,
        ).strip()

    def write(self, member, data):
        path = self.root / member
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)

    def xml(self, path, name, base, *uris):
        scripts = "".join(f'<script uri="{uri}"/>' for uri in uris)
        self.write(path, f'<component name="{name}" extends="{base}">{scripts}</component>'.encode())

    def commit(self, message):
        self.git("add", ".")
        self.git("commit", "-qm", message)
        return self.git("rev-parse", "HEAD")

    def test_accepts_declared_ownership_from_git_not_worktree(self):
        self.xml(self.player, "VideoPlayer", "Group", "https://example.invalid/factory.brs")
        proof = verify_component_boundaries(self.head)
        self.assertEqual(proof["source_revision"], self.head)
        self.assertEqual(proof["bridge_boundary"], "PASS")
        self.assertEqual(proof["declared_host_assets"], 0)
        self.assertEqual(proof["runtime"], "NOT_RUN")

    def test_main_scene_owns_shared_lifecycle_only_with_library_root(self):
        self.assertEqual(verify_component_boundaries(self.head)["main_scene_boundary"], "PASS")
        self.xml("xupertv-lib/src/components/Unrelated.xml", "Unrelated", "Group",
                 "pkg:/" + self.scene_helpers[-1])
        with self.assertRaisesRegex(ValueError, "MainScene.*consumer"):
            verify_component_boundaries(self.commit("Borrow scene lifecycle script"))

    def test_main_scene_rejects_flat_duplicate(self):
        self.write("xupertv-lib/src/source/SceneOverlayNavigation.brs", b"sub Init()\nend sub")
        with self.assertRaisesRegex(ValueError, "Misplaced or duplicate MainScene"):
            verify_component_boundaries(self.commit("Restore obsolete scene helper"))

    def test_settings_requires_exclusive_component_and_helpers(self):
        self.assertEqual(verify_component_boundaries(self.head)["settings_boundary"], "PASS")
        self.xml("xupertv-lib/src/components/Unrelated.xml", "Unrelated", "Group",
                 "pkg:/" + self.settings_parts[-1])
        with self.assertRaisesRegex(ValueError, "SettingsScreen.*consumer"):
            verify_component_boundaries(self.commit("Borrow private settings presentation"))

    def test_settings_rejects_flat_duplicate(self):
        self.write("xupertv-lib/src/source/SettingsOptionNavigation.brs", b"sub Init()\nend sub")
        with self.assertRaisesRegex(ValueError, "Misplaced or duplicate SettingsScreen"):
            verify_component_boundaries(self.commit("Restore obsolete settings helper"))

    def test_setup_cannot_borrow_the_host_splash(self):
        self.write("xupertv-lib/src/components/SetupScreen.xml",
                   b'<component name="SetupScreen" extends="Group"><children>'
                   b'<Poster uri="pkg:/images/splash_hd.jpg"/></children></component>')
        with self.assertRaisesRegex(ValueError, "Missing local project resource"):
            verify_component_boundaries(self.commit("Borrow the host splash from setup"))

    def test_rejects_remote_missing_and_cross_project_scripts(self):
        for uri in ("https://example.invalid/factory.brs", "pkg:/components/bridge/BridgeTask.brs",
                    "pkg:/source/Main.brs", "pkg:/../source/Main.brs"):
            with self.subTest(uri=uri):
                self.xml(self.player, "VideoPlayer", "Group", uri)
                with self.assertRaisesRegex(ValueError, "local|project|portable"):
                    verify_component_boundaries(self.commit("Introduce invalid dependency"))

    def test_rejects_factory_consumer_and_duplicate_component(self):
        path = "xupertv-lib/src/components/Unrelated.xml"
        self.xml(path, "Unrelated", "Group", "pkg:/" + self.factory)
        with self.assertRaisesRegex(ValueError, "factory consumer"):
            verify_component_boundaries(self.commit("Import the private factory"))
        self.xml(path, "videoplayer", "Group")
        with self.assertRaisesRegex(ValueError, "Duplicate SceneGraph component"):
            verify_component_boundaries(self.commit("Duplicate the player type"))

    def test_rejects_duplicate_script_and_undeclared_host_asset(self):
        self.xml(self.player, "VideoPlayer", "Group", "pkg:/" + self.factory,
                 "pkg:/" + self.factory)
        with self.assertRaisesRegex(ValueError, "Duplicate local script"):
            verify_component_boundaries(self.commit("Duplicate the factory include"))
        self.xml(self.player, "VideoPlayer", "Group", "pkg:/" + self.factory)
        self.write("xupertv-lib/src/components/Unrelated.xml",
                   b'<component name="Unrelated" extends="Group"><children>'
                   b'<Poster uri="pkg:/images/splash_hd.jpg"/></children></component>')
        with self.assertRaisesRegex(ValueError, "Missing local project resource"):
            verify_component_boundaries(self.commit("Borrow an undeclared host asset"))

    def test_rejects_obsolete_bridge_paths_and_incomplete_task_pair(self):
        old = "xupertv-lib/src/components/bridge/BridgeTask.brs"
        self.write(old, b"duplicated obsolete task")
        with self.assertRaisesRegex(ValueError, "Obsolete Bridge"):
            verify_component_boundaries(self.commit("Restore obsolete task path"))
        (self.root / old).unlink()
        (self.root / ("xupertv-lib/src/" + self.task)).unlink()
        with self.assertRaisesRegex(ValueError, "Missing.*Bridge"):
            verify_component_boundaries(self.commit("Remove co-located task script"))

    def test_catalog_state_requires_independent_owner(self):
        old = "xupertv-lib/src/components/HomeScreen/CatalogStateView/CatalogStateView"
        for suffix in (".xml", ".brs"):
            current = self.root / ("xupertv-lib/src/" + self.catalog + suffix)
            destination = self.root / (old + suffix)
            destination.parent.mkdir(parents=True, exist_ok=True)
            current.rename(destination)
        self.xml(old + ".xml", "CatalogStateView", "Group",
                 "pkg:/components/HomeScreen/CatalogStateView/CatalogStateView.brs")
        with self.assertRaisesRegex(ValueError, "CatalogStateView"):
            verify_component_boundaries(self.commit("Reintroduce HomeScreen ownership"))

    def test_catalog_state_script_not_imported_by_consumers(self):
        self.xml(self.player, "VideoPlayer", "Group", "pkg:/" + self.factory,
                 "pkg:/" + self.catalog + ".brs")
        with self.assertRaisesRegex(ValueError, "CatalogStateView"):
            verify_component_boundaries(self.commit("Bypass CatalogStateView node contract"))

    def test_catalog_state_requires_single_complete_component(self):
        (self.root / self.catalog_xml).unlink()
        with self.assertRaisesRegex(ValueError, "CatalogStateView"):
            verify_component_boundaries(self.commit("Remove CatalogStateView declaration"))

    def test_portal_rejects_obsolete_service_member(self):
        self.write("xupertv-lib/src/source/PortalRouting.brs", b"duplicated obsolete script")
        with self.assertRaisesRegex(ValueError, "PortalService"):
            verify_component_boundaries(self.commit("Reintroduce dispersed routing"))

    def test_portal_rejects_missing_service_member(self):
        (self.root / "xupertv-lib/src/source/PortalService/PortalSessionState.brs").unlink()
        with self.assertRaisesRegex(ValueError, "PortalService"):
            verify_component_boundaries(self.commit("Remove session owner"))

    def test_portal_rejects_import_of_private_transport(self):
        self.xml(self.player, "VideoPlayer", "Group", "pkg:/" + self.factory,
                 "pkg:/" + self.portal + "PortalAttemptBudget.brs")
        with self.assertRaisesRegex(ValueError, "PortalService"):
            verify_component_boundaries(self.commit("Borrow private transport policy"))

    def test_portal_rejects_changed_task_type(self):
        self.xml("xupertv-lib/src/" + self.portal + "PortalRequestTask.xml",
                 "PortalRequestTask", "Group",
                 *("pkg:/" + self.portal + name + ".brs" for name in self.portal_private))
        with self.assertRaisesRegex(ValueError, "PortalService"):
            verify_component_boundaries(self.commit("Change transport execution boundary"))

    def test_portal_shared_dependencies_allow_explicit_consumers(self):
        self.xml(self.player, "VideoPlayer", "Group", "pkg:/" + self.factory,
                 "pkg:/" + self.watch_context, "pkg:/" + self.watch_store,
                 *("pkg:/" + member for member in self.portal_shared))
        proof = verify_component_boundaries(self.commit("Import shared Portal dependencies"))
        self.assertEqual(proof["portal_service_boundary"], "PASS")

    def test_portal_session_stays_in_global_source_scope(self):
        path = self.root / "xupertv-lib/src/source/PortalService/PortalSessionState.brs"
        path.rename(self.root / ("xupertv-lib/src/" + self.portal + path.name))
        with self.assertRaisesRegex(ValueError, "PortalService"):
            verify_component_boundaries(self.commit("Hide shared session from source scope"))

    def test_visual_components_keep_their_scripts_with_their_owner(self):
        for name in ("FocusFrame", "LoadingIndicator", "DebugScreen"):
            with self.subTest(component=name):
                root = self.root / "xupertv-lib/src/components"
                directory = root / name
                for extension in ("xml", "brs"):
                    (directory / f"{name}.{extension}").rename(root / f"{name}.{extension}")
                self.xml(f"xupertv-lib/src/components/{name}.xml", name, "Group",
                         f"pkg:/components/{name}.brs")
                with self.assertRaisesRegex(ValueError, name):
                    verify_component_boundaries(self.commit("Move visual component to root"))
                for extension in ("xml", "brs"):
                    (root / f"{name}.{extension}").rename(directory / f"{name}.{extension}")
                self.xml(f"xupertv-lib/src/components/{name}/{name}.xml", name, "Group",
                         f"pkg:/components/{name}/{name}.brs")
                self.commit("Restore the component owner")

    def test_visual_component_script_cannot_be_imported_by_another_node(self):
        self.xml(self.player, "VideoPlayer", "Group", "pkg:/" + self.factory,
                 "pkg:/components/FocusFrame/FocusFrame.brs")
        with self.assertRaisesRegex(ValueError, "FocusFrame"):
            verify_component_boundaries(self.commit("Bypass the focus node contract"))

"""Comprueba la procedencia de los scripts de pruebas Roku."""
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

from source_locator import current_product, revision_bytes


VIDEO_BRIDGE = "components/VideoPlayer/bridge"
BRIDGE_TASKS = ("BridgeTask.xml", "BridgeTask.brs")
PRODUCT = "components/HomeScreen/HomeScreen.brs"
LEGACY = "components/17c82.brs"


class SourceLocatorTests(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.repo = Path(work.name)

    def put(self, name):
        path = self.repo / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("fixture", encoding="utf-8")
        return path

    def test_legacy_root_with_historical_name(self):
        path = self.put(f"XuperTV Roku vmanguangua fixed/{LEGACY}")
        self.assertEqual(current_product(self.repo, PRODUCT), path)

    def test_split_alias_resolves_only_library(self):
        self.put("xupertv-app/src/manifest")
        path = self.put(f"xupertv-lib/src/{PRODUCT}")
        self.assertEqual(current_product(self.repo, LEGACY), path)

    def test_split_layout_refuses_wrong_and_duplicate_owner(self):
        self.put("xupertv-app/src/manifest")
        self.put("xupertv-lib/src/components/Other.brs")
        self.put(f"xupertv-app/src/{PRODUCT}")
        with self.assertRaisesRegex(ValueError, "wrong split root"):
            current_product(self.repo, PRODUCT)
        self.put(f"xupertv-lib/src/{PRODUCT}")
        with self.assertRaisesRegex(ValueError, "ambiguous"):
            current_product(self.repo, PRODUCT)

    def commit(self):
        """Registra un árbol sintético independiente del contenido del checkout."""
        subprocess.run(["git", "init", "-q", str(self.repo)], check=True)
        subprocess.run(["git", "-C", str(self.repo), "add", "."], check=True)
        subprocess.run(["git", "-C", str(self.repo), "-c", "user.name=Fixture",
                        "-c", "user.email=fixture@example.test", "commit",
                        "-qm", "Record fixture"], check=True)
        return "HEAD"

    def test_subtitle_parser_resolves_split_from_historical_alias(self):
        self.put("xupertv-app/src/manifest")
        parser = "components/VideoPlayer/subtitles/SubtitleTask.brs"
        self.put(f"xupertv-lib/src/{parser}")
        self.assertEqual(revision_bytes(self.repo, self.commit(),
                                        "components/Tasks/subtitle_task.brs"), b"fixture")

    def test_subtitle_renderer_uses_its_own_split_component(self):
        self.put("xupertv-app/src/manifest")
        self.put("xupertv-lib/src/components/VideoPlayer/VideoPlayer.brs").write_bytes(b"player")
        renderer = "components/VideoPlayer/subtitles/ApplicationSubtitles.brs"
        self.put(f"xupertv-lib/src/{renderer}").write_bytes(b"renderer")
        self.assertEqual(revision_bytes(self.repo, self.commit(), "components/5ac93.brs",
                                        split_path=renderer), b"renderer")

    def test_subtitle_renderer_preserves_historical_git_source(self):
        self.put("xupertv-roku/components/5ac93.brs")
        renderer = "components/VideoPlayer/subtitles/ApplicationSubtitles.brs"
        self.assertEqual(revision_bytes(self.repo, self.commit(), "components/5ac93.brs",
                                        split_path=renderer), b"fixture")

    def test_settings_member_preserves_exact_historical_and_current_layout(self):
        self.put("xupertv-app/src/manifest")
        old = "source/SettingsOptionNavigation.brs"
        current = "components/SettingsScreen/SettingsOptionNavigation.brs"
        prior = self.put("xupertv-lib/src/" + old)
        revision = self.commit()
        self.assertEqual(current_product(self.repo, current), prior)
        prior.rename(self.put("xupertv-lib/src/" + current))
        self.assertEqual(revision_bytes(self.repo, revision, current), b"fixture")
        self.assertEqual(current_product(self.repo, old), self.repo / "xupertv-lib/src" / current)
        self.put("xupertv-lib/src/" + old)
        with self.assertRaisesRegex(ValueError, "ambiguous"):
            current_product(self.repo, current)

    def test_bridge_task_resolves_historical_and_current_exactly_once(self):
        for name in BRIDGE_TASKS:
            with self.subTest(name=name):
                path = self.put(f"xupertv-roku/components/Tasks/{name}")
                self.assertEqual(current_product(self.repo, f"{VIDEO_BRIDGE}/{name}"), path)
                path.unlink()
        # El helper de pruebas prepara directamente la raíz del layout vigente.
        shutil.rmtree(self.repo / "xupertv-roku")
        self.put("xupertv-app/src/manifest")
        for name in BRIDGE_TASKS:
            with self.subTest(name=name):
                path = self.put(f"xupertv-lib/src/{VIDEO_BRIDGE}/{name}")
                self.assertEqual(current_product(self.repo, f"components/bridge/{name}"), path)
        self.put(f"xupertv-lib/src/components/bridge/{BRIDGE_TASKS[0]}")
        with self.assertRaisesRegex(ValueError, "ambiguous"):
            current_product(self.repo, f"{VIDEO_BRIDGE}/{BRIDGE_TASKS[0]}")

    def test_bridge_factory_refuses_two_equivalent_sources(self):
        self.put("xupertv-app/src/manifest")
        path = self.put(f"xupertv-lib/src/{VIDEO_BRIDGE}/VideoBridgeFactory.brs")
        prior = "source/VideoBridgeFactory.brs"
        self.assertEqual(current_product(self.repo, prior), path)
        self.put(f"xupertv-lib/src/{prior}")
        with self.assertRaisesRegex(ValueError, "ambiguous"):
            current_product(self.repo, prior)

    def test_portal_services_resolve_current_and_historical_without_ambiguity(self):
        self.put("xupertv-app/src/manifest")
        paths = (
            ("components/portal/PortalRequestTask.brs", "components/PortalService/PortalRequestTask.brs"),
            ("source/PortalRouting.brs", "components/PortalService/PortalRouting.brs"),
            ("source/PortalSessionState.brs", "source/PortalService/PortalSessionState.brs"),
            ("source/PortalIdentityHelpers.brs", "source/PortalService/PortalIdentityHelpers.brs"),
        )
        for prior, target in paths:
            with self.subTest(prior=prior):
                path = self.put("xupertv-lib/src/" + target)
                self.assertEqual(current_product(self.repo, prior), path)
                stale = self.put("xupertv-lib/src/" + prior)
                with self.assertRaisesRegex(ValueError, "ambiguous"):
                    current_product(self.repo, prior)
                stale.unlink()
                path.unlink()

    def test_debug_screen_resolves_grouped_and_historical_without_ambiguity(self):
        self.put("xupertv-app/src/manifest")
        for extension in ("brs", "xml"):
            prior = f"components/DebugScreen.{extension}"
            grouped = f"components/DebugScreen/DebugScreen.{extension}"
            path = self.put("xupertv-lib/src/" + grouped)
            self.assertEqual(current_product(self.repo, prior), path)
            stale = self.put("xupertv-lib/src/" + prior)
            with self.assertRaisesRegex(ValueError, "ambiguous"):
                current_product(self.repo, grouped)
            path.unlink()
            self.assertEqual(current_product(self.repo, grouped), stale)
            stale.unlink()

    def test_watch_context_resolves_legacy_and_grouped_without_ambiguity(self):
        self.put("xupertv-app/src/manifest")
        legacy = "source/WatchPersistenceContext.brs"
        grouped = "source/WatchPersistence/WatchPersistenceContext.brs"
        path = self.put("xupertv-lib/src/" + grouped)
        self.assertEqual(current_product(self.repo, legacy), path)
        old = self.put("xupertv-lib/src/" + legacy)
        with self.assertRaisesRegex(ValueError, "ambiguous"):
            current_product(self.repo, grouped)
        path.unlink()
        self.assertEqual(current_product(self.repo, grouped), old)

    def test_layout_refuses_partial_and_mixed_sources(self):
        self.put("xupertv-app/src/manifest")
        with self.assertRaisesRegex(ValueError, "Incomplete"):
            current_product(self.repo, PRODUCT)
        self.put(f"xupertv-roku/{PRODUCT}")
        with self.assertRaisesRegex(ValueError, "Mixed"):
            current_product(self.repo, PRODUCT)


if __name__ == "__main__":
    unittest.main()

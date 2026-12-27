"""Verifica las particiones y la separación entre revisión y estado local."""

from pathlib import Path
import tempfile
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from inventory_build import classify, git, inventory


class BuildInventoryTest(unittest.TestCase):

    def test_domains_and_unknown_fail_closed(self):
        inputs = {
            "build/profile.json": "configuration",
            "build/declarative/managed_build.py": "script",
            "build/roku-only/hls/player_fixture.brs": "fixture",
            "build/manifests/revision/build-manifest.json": "historical",
            "build/roku-only/__pycache__/probe.pyc": "temporary",
            "build/outputs/candidate.zip": "distributable",
        }
        for path, category in inputs.items():
            self.assertEqual(classify(path, "tracked_at_revision")[0], category)
        with self.assertRaisesRegex(ValueError, "Unadjudicated"):
            classify("build/unknown.bin", "ignored_local")

    def test_standalone_factory_is_the_only_adjudicated_profile_source(self):
        self.assertEqual(classify(
            "build/roku-only/profiles/VideoBridgeFactory.brs", "tracked_at_revision"
        ), ("configuration", "standalone_profile_source_override"))
        with self.assertRaisesRegex(ValueError, "Unadjudicated"):
            classify("build/roku-only/profiles/OtherSource.brs", "tracked_at_revision")

    def test_committed_ignored_and_untracked_are_not_conflated(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            git(root, "init", "-q")
            (root / ".gitignore").write_text("*.pyc\n")
            (root / "build").mkdir()
            (root / "build/profile.json").write_text("{}\n")
            git(root, "add", ".")
            git(root, "-c", "user.name=Fixture", "-c", "user.email=x@example.invalid",
                "commit", "-qm", "Inventory fixture")
            (root / "build/unreadable.pyc").symlink_to("missing")
            (root / "build/untracked.zip").symlink_to("also-missing")
            rows = inventory(root, "HEAD")
            self.assertEqual(rows["counts_by_presence"],
                             {"tracked_at_revision": 1, "ignored_local": 1, "untracked_local": 1})
            self.assertEqual(rows["counts_by_category"]["distributable"], 1)
            self.assertEqual(rows["counts_by_category"]["temporary"], 1)
            self.assertEqual(len(rows["entries"]), 3)

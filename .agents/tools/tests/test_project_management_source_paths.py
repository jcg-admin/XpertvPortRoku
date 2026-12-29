"""Controla el cambio de raíz sin reescribir localizadores ni aceptar duplicados."""

from pathlib import Path
import subprocess
import tempfile
import unittest

from project_management_source_paths import (
    CURRENT_APP,
    HISTORICAL_APP,
    SPLIT_ROOTS,
    app_relative,
    current_path,
    revision_source_inventory,
    worktree_source_inventory,
)


class ManagementSourcePathsTest(unittest.TestCase):

    def test_preserves_locator_and_maps_worktree_in_both_directions(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            for tree in (HISTORICAL_APP, CURRENT_APP):
                product = root / tree
                product.mkdir()
                for locator_root in (HISTORICAL_APP, CURRENT_APP):
                    locator = f"{locator_root}/components/Tasks/example.brs"
                    self.assertEqual(app_relative(locator), "components/Tasks/example.brs")
                    self.assertEqual(current_path(root, locator), product / app_relative(locator))
                self.assertEqual(current_path(root, "doc/example.rst"), root / "doc/example.rst")
                product.rmdir()

    def test_rejects_missing_or_duplicate_product_root(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            locator = f"{HISTORICAL_APP}/source/example.brs"
            with self.assertRaisesRegex(ValueError, "exactly one"):
                current_path(root, locator)
            for tree in (HISTORICAL_APP, CURRENT_APP):
                (root / tree).mkdir()
            with self.assertRaisesRegex(ValueError, "exactly one"):
                current_path(root, locator)

    def test_split_resolves_each_file_and_rejects_shadowing(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            app, library = (root / name for name in SPLIT_ROOTS)
            (app / "source").mkdir(parents=True)
            (library / "source").mkdir(parents=True)
            (app / "source/Main.brs").write_bytes(b"main")
            helper = library / "source/Helper.brs"
            helper.write_bytes(b"helper")

            self.assertEqual(
                current_path(root, f"{HISTORICAL_APP}/source/Helper.brs"),
                helper,
            )
            self.assertEqual(
                app_relative("xupertv-app/src/source/Main.brs"),
                "source/Main.brs",
            )

            clone = app / "source/Helper.brs"
            clone.write_bytes(helper.read_bytes())
            with self.assertRaisesRegex(ValueError, "Ambiguous"):
                current_path(root, f"{CURRENT_APP}/source/Helper.brs")
            with self.assertRaisesRegex(ValueError, "Ambiguous"):
                worktree_source_inventory(root)
            clone.unlink()
            (root / CURRENT_APP).mkdir()
            with self.assertRaisesRegex(ValueError, "exactly one"):
                worktree_source_inventory(root)

    def test_git_inventory_uses_exact_commit_not_current_staging(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)

            def run(*args):
                return subprocess.check_output(["git", "-C", str(root), *args])

            run("init", "-q")
            run("config", "user.name", "Fixture")
            run("config", "user.email", "fixture@example.test")
            old = root / CURRENT_APP
            old.mkdir()
            (old / "manifest").write_bytes(b"old")
            run("add", "-A")
            run("commit", "-qm", "Record historical layout")
            prior = run("rev-parse", "HEAD").decode().strip()

            app, library = (root / name for name in SPLIT_ROOTS)
            app.mkdir(parents=True)
            library.mkdir(parents=True)
            (old / "manifest").rename(app / "manifest")
            old.rmdir()
            (library / "Helper.brs").write_bytes(b"helper")
            (library / "manifest").write_bytes(b"descriptor only")
            self.assertEqual(current_path(root, f"{CURRENT_APP}/manifest"), app / "manifest")
            run("add", "-A")
            self.assertEqual(revision_source_inventory(root, prior), {
                "manifest": "xupertv-roku/manifest",
            })
            actual = worktree_source_inventory(root)
            self.assertEqual(actual, {
                "manifest": "xupertv-app/src/manifest",
                "Helper.brs": "xupertv-lib/src/Helper.brs",
            })
            run("commit", "-qm", "Record split")
            self.assertEqual(revision_source_inventory(root, "HEAD"), actual)
            (app / "Helper.brs").write_bytes(b"helper")
            run("add", "-A")
            run("commit", "-qm", "Record accidental duplicate")
            with self.assertRaisesRegex(ValueError, "Ambiguous"):
                revision_source_inventory(root, "HEAD")

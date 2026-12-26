"""Contrasta nombres Git y nombres materializados sin requerir Windows."""

from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
if (TOOLS / "verify_git_checkout_case.py").is_file():
    from verify_git_checkout_case import inspect
else:
    from verify_semantic_routes import check_references

    def inspect(root, reference="HEAD", base=None):
        try:
            check_references({p.relative_to(root).as_posix(): p.read_bytes()
                              for p in root.rglob("*") if p.is_file() and ".git" not in p.parts})
            return {"ok": True, "case_only_changes": []}
        except ValueError:
            return {"ok": False, "case_only_changes": []}


def git(root, *args):
    return subprocess.check_output(["git", "-c", "user.name=Fixture",
                                    "-c", "user.email=fixture@example.invalid",
                                    "-C", str(root), *args], text=True, stderr=subprocess.PIPE)


class GitCheckoutCaseTest(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory(prefix="xpr-git-case-")
        self.addCleanup(scratch.cleanup)
        self.root = Path(scratch.name)
        git(self.root, "init", "--quiet")

    def add_file(self, name):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("fixture\n", encoding="ascii")

    def commit(self):
        git(self.root, "add", ".")
        git(self.root, "commit", "--quiet", "-m", "Fixture tree")

    def test_directory_alias_with_distinct_children(self):
        self.add_file("Docs/one")
        self.add_file("docs/two")
        self.commit()
        self.assertFalse(inspect(self.root)["ok"])

    def test_file_and_directory_alias(self):
        self.add_file("Media")
        self.add_file("media/title")
        self.commit()
        self.assertFalse(inspect(self.root)["ok"])

    def test_stale_checkout_case_is_not_valid(self):
        self.add_file("Menu.brs")
        self.commit()
        (self.root / "Menu.brs").rename(self.root / "menu.brs")
        self.assertFalse(inspect(self.root)["ok"])

    def test_extra_untracked_case_alias_is_rejected(self):
        self.add_file("Menu.brs")
        self.commit()
        self.add_file("menu.brs")
        if len([p for p in self.root.iterdir() if p.name.casefold() == "menu.brs"]) < 2:
            self.skipTest("This fixture requires an FS supporting both spellings")
        self.assertFalse(inspect(self.root)["ok"])

    def test_two_step_case_only_rename_is_verifiable(self):
        self.add_file("Menu.brs")
        self.commit()
        old = git(self.root, "rev-parse", "HEAD").strip()
        git(self.root, "mv", "Menu.brs", "TemporaryMenu.brs")
        git(self.root, "mv", "TemporaryMenu.brs", "menu.brs")
        self.commit()
        result = inspect(self.root, base=old)
        self.assertTrue(result["ok"])
        self.assertEqual(result["case_only_changes"], [["Menu.brs", "menu.brs"]])
        self.assertFalse(inspect(self.root, reference=old)["ok"])


if __name__ == "__main__":
    unittest.main()

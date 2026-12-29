"""Verifica las entradas POSIX de selección y preflight sin red ni paquetes."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]


@unittest.skipUnless(shutil.which("git") and shutil.which("sh"), "Requires Git and sh")
class VerificationProfileEntryTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        for name in ("verify.sh", "python_path.sh", "verification_scope.py",
                     "branch_flow.sh"):
            dest = self.root / "build/ci" / name
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / "build/ci" / name, dest)
        self.env = dict(os.environ, PYTHON=sys.executable)

    def write(self, name, content):
        dest = self.root / name
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_text(content, encoding="utf-8")
        return dest

    def git(self, *args):
        return subprocess.check_output(["git", *args], cwd=self.root, text=True).strip()

    def commit(self):
        self.git("add", ".")
        self.git("commit", "-qm", "Record fixture")
        return self.git("rev-parse", "HEAD")

    def run_sh(self, *args, **env):
        return subprocess.run(
            ["sh", *args], cwd=self.root, env=dict(self.env, **env),
            text=True, capture_output=True, timeout=20,
        )

    def test_documentation_entry_skips_product_and_rejects_source(self):
        self.git("init", "-q")
        self.git("config", "user.name", "Fixture")
        self.git("config", "user.email", "fixture@example.invalid")
        self.write(".agents/tools/git_gate.py", 'print("Fixture Git Gate")\n')
        self.write(".agents/tools/verify.py", 'print("Fixture structure and resources")\n')
        self.write("doc/quality/fixture.rst", "Title\n=====\n")
        base = self.commit()
        self.write("doc/quality/fixture.rst", "Title\n=====\n\nUpdated.\n")
        self.commit()
        result = self.run_sh("build/ci/verify.sh", base,
                             XPR_CI_PROFILE="documentation", XPR_CI_TARGET="develop")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Fixture Git Gate", result.stdout)
        self.assertIn("Fixture structure and resources", result.stdout)
        self.assertIn("product tests NOT_RUN", result.stdout)
        self.write("xupertv-app/src/source/Main.brs", "sub Main()\nend sub\n")
        self.commit()
        rejected = self.run_sh("build/ci/verify.sh", base,
                               XPR_CI_PROFILE="documentation", XPR_CI_TARGET="develop")
        self.assertNotEqual(rejected.returncode, 0)
        self.assertNotIn("Documentation verification complete", rejected.stdout)

    def test_publication_work_preflight_and_full_permanent(self):
        base, head = "a"*40, "b"*40
        self.write(".agents/tools/branch_flow.py",
                   "import sys\n"
                   f"print('{base} {base}' if sys.argv[1] == 'plan' else '{head}')\n")
        self.write("build/ci/verify.sh", '#!/bin/sh\necho "FULL $XPR_CI_PROFILE"\n')
        fake_git = self.write("fake-bin/git", '#!/bin/sh\necho "PUSH $XPR_BRANCH_FLOW"\n')
        fake_git.chmod(0o755)
        self.env["PATH"] = str(fake_git.parent) + os.pathsep + self.env["PATH"]
        for branch, mode, full in (
            ("docs/guide", "preflight", False),
            ("fix/issue", "full", True),
            ("test", "preflight", True),
            ("feature/experimental-engine", "preflight", True),
        ):
            with self.subTest(branch=branch, mode=mode):
                result = self.run_sh("build/ci/branch_flow.sh", "apply", branch, head,
                                     XPR_LOCAL_CI=mode, XPR_CI_PROFILE="documentation")
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertIn("PUSH apply", result.stdout)
                self.assertEqual("FULL full" in result.stdout, full)
                self.assertIn("PUBLISHED; source only", result.stdout)


if __name__ == "__main__":
    unittest.main()

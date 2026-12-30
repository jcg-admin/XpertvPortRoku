"""Prueba la delegación experimental con Git real y herramientas controladas."""

import json
import os
from pathlib import Path
import subprocess
import shutil
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[2]
ENTRY = ROOT / "build/ci/media_experiment_ci.sh"


@unittest.skipUnless(os.name == "posix" and shutil.which("sh") and shutil.which("git"), "Requires POSIX fixtures")
class MediaExperimentEntryTests(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory(prefix="media CI fixture ")
        self.addCleanup(work.cleanup)
        self.work = Path(work.name)
        self.repo = self.work / "repo"
        self.repo.mkdir()
        self.tools = self.work / "tools"
        self.bin = self.work / "bin"
        self.trace = self.work / "trace"
        self.write(self.repo / "build/ci/media_experiment_ci.sh", ENTRY.read_text())
        self.write(self.repo / "build/ci/media_experiment_verify.sh",
                   '''#!/bin/sh
set -eu
[ -x "$1" ] || exit 2
printf '%s\\n' "$1" >> "$TRACE"
exit "${RUNNER_EXIT:-0}"
''')
        self.write(self.repo / ".agents/tools/git_gate.py", "print('fixture checked')\n")
        self.write(self.repo / "tests/ci/test_media_experiment_workflow.py",
                   "import unittest\nclass TestFixture(unittest.TestCase):\n def test_workflow(self): pass\n")
        self.write(self.repo / "tests/ci/test_media_experiment_ci.py", "# Fixture\n")
        for name in ("package.json", "package-lock.json"):
            data = (ROOT / "build/toolchain/brs" / name).read_text()
            self.write(self.repo / "build/toolchain/brs" / name, data)
            self.write(self.tools / name, data)
        self.write(self.tools / "node_modules/brs/package.json", '{"version":"0.45.0"}')
        self.write(self.tools / "node_modules/.bin/brs", "#!/bin/sh\nexit 0\n").chmod(0o755)
        self.write(self.bin / "node", "#!/bin/sh\nprintf 'v22.16.0\\n'\n").chmod(0o755)
        self.write(self.bin / "npm", '''#!/bin/sh
set -eu
case "$1" in
    --version) printf '10.9.2\\n' ;;
    ci)
        case " $* " in *" --ignore-scripts "*) ;; *) exit 8 ;; esac
        case " $* " in *" --registry=https://registry.npmjs.org/ "*) ;; *) exit 8 ;; esac
        [ -z "${NPM_CONFIG_REGISTRY-}" ] || exit 8
        mkdir -p node_modules/brs node_modules/.bin
        printf '{"version":"0.45.0"}' > node_modules/brs/package.json
        printf '#!/bin/sh\\nexit 0\\n' > node_modules/.bin/brs
        chmod +x node_modules/.bin/brs
        ;;
    *) exit 8 ;;
esac
''').chmod(0o755)
        for tool in ("ffmpeg", "ffprobe"):
            self.write(self.bin / tool, "#!/bin/sh\nexit 0\n").chmod(0o755)
        self.git("init", "-q")
        self.git("add", ".")
        self.git("commit", "-qm", "Base fixture")
        self.base = self.git("rev-parse", "HEAD")
        self.write(self.repo / "README", "next\n")
        self.git("add", ".")
        self.git("commit", "-qm", "Review fixture")
        self.head = self.git("rev-parse", "HEAD")

    def write(self, path, contents):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(contents, encoding="utf-8")
        return path

    def git(self, *args):
        return subprocess.check_output(
            ["git", "-c", "user.name=Fixture", "-c", "user.email=fixture@example.invalid",
             "-c", "core.hooksPath=/dev/null", *args], cwd=self.repo, text=True).strip()

    def run_entry(self, base=None, head=None, mode=None, **env):
        return subprocess.run(
            ["sh", "build/ci/media_experiment_ci.sh",
             self.base if base is None else base, self.head if head is None else head,
             *(mode if mode is not None else ["--existing", str(self.tools)])],
            cwd=self.repo, text=True, capture_output=True, timeout=30,
            env=dict(os.environ, PATH=f"{self.bin}{os.pathsep}{os.environ['PATH']}",
                     TRACE=str(self.trace), **env))

    def test_exact_commit_uses_verified_existing_brs(self):
        result = self.run_entry()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.trace.read_text().strip(),
                         str(self.tools / "node_modules/.bin/brs"))

    def test_wrong_head_malformed_base_or_dirty_checkout_never_runs_worker(self):
        for base, head in ((self.base, self.base), ("main", self.head),
                           ("0" * 40, self.head)):
            with self.subTest(base=base, head=head):
                self.assertNotEqual(self.run_entry(base, head).returncode, 0)
                self.assertFalse(self.trace.exists())
        self.write(self.repo / "untracked", "dirty")
        self.assertNotEqual(self.run_entry().returncode, 0)
        self.assertFalse(self.trace.exists())

    def test_mutated_tool_lock_or_version_never_runs_worker(self):
        lock = self.tools / "package-lock.json"
        locked = lock.read_text()
        self.write(lock, "{}")
        self.assertNotEqual(self.run_entry().returncode, 0)
        self.assertFalse(self.trace.exists())
        self.write(lock, locked)
        self.write(self.tools / "node_modules/brs/package.json", '{"version":"0.45.1"}')
        self.assertNotEqual(self.run_entry().returncode, 0)
        self.assertFalse(self.trace.exists())

    def test_restore_uses_ephemeral_locked_tool_and_propagates_worker_failure(self):
        result = self.run_entry(mode=["--restore"], RUNNER_EXIT="7",
                                NPM_CONFIG_REGISTRY="https://wrong.invalid/")
        self.assertEqual(result.returncode, 7, result.stderr)
        self.assertFalse(Path(self.trace.read_text().strip()).exists())
        self.assertFalse((self.repo / "node_modules").exists())

    def test_nonregistry_lock_fails_before_install_or_verification(self):
        lock = self.repo / "build/toolchain/brs/package-lock.json"
        data = json.loads(lock.read_text())
        data["packages"]["node_modules/brs"]["resolved"] = "https://wrong.invalid/brs.tgz"
        self.write(lock, json.dumps(data))
        self.git("add", ".")
        self.git("commit", "-qm", "Bad lock fixture")
        self.head = self.git("rev-parse", "HEAD")
        result = self.run_entry(mode=["--restore"])
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Unpinned or non-registry dependency", result.stderr)
        self.assertFalse(self.trace.exists())

"""Prueba el límite público sin construir ni descargar herramientas."""

import os
from pathlib import Path
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest


ROOT = Path(__file__).resolve().parents[2]
ENTRY = ROOT / "build/ci/verify.sh"
CONTRACT = (".agents/workspace/build-engineering/runs/coord-roku-lab-preflight/"
            "corrected-source/first-construction-for-review.json")


@unittest.skipUnless(shutil.which("sh") and shutil.which("git"), "Requires sh and Git")
class PublicVerificationTest(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory(prefix="public xpr verification ")
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.git("init", "-q")
        self.git("config", "user.name", "Fixture User")
        self.git("config", "user.email", "fixture@example.test")
        self.git("commit", "-q", "--allow-empty", "-m", "Base")
        self.base = self.git("rev-parse", "HEAD")
        self.git("config", "core.autocrlf", "true")
        contract = self.root / CONTRACT
        contract.parent.mkdir(parents=True)
        contract.write_bytes(b'{\r\n  "fixture": true\r\n}\r\n')
        self.git("add", CONTRACT)
        self.git("commit", "-qm", "Track the contract")
        (self.root / ".gitattributes").write_bytes(f"/{CONTRACT} text eol=lf\n".encode())
        self.git("add", ".gitattributes")
        self.git("commit", "-qm", "Pin the contract checkout EOL")
        self.assertIn("i/lf", self.git("ls-files", "--eol", CONTRACT))
        self.assertIn("w/crlf", self.git("ls-files", "--eol", CONTRACT))
        self.assertEqual(self.git("status", "--porcelain"), "")

    def git(self, *args):
        return subprocess.check_output(["git", *args], cwd=self.root, text=True).strip()

    def install_split_channel(self, resource_case):
        scripts = (
            ".agents/tools/verify.py", ".agents/tools/roku_channel_root.py",
            "build/roku/prepare_sources.py", "build/roku-only/build_candidate.py",
        )
        for script in scripts:
            destination = self.root / script
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / script, destination)
        composer = self.root / scripts[2]
        composer.rename(composer.with_name("actual_prepare_sources.py"))
        composer.write_text(
            "import os\nfrom pathlib import Path\nimport runpy\n"
            "with open(os.environ['FIXTURE_COMPOSITIONS'], 'a') as log:\n"
            "    log.write('compose\\n')\n"
            "runpy.run_path(str(Path(__file__).with_name('actual_prepare_sources.py')), "
            "run_name='__main__')\n", encoding="utf-8",
        )
        assets = ("icon_focus_hd.png", "icon_side_hd.png", "splash_hd.jpg", "splash_fhd.jpg")
        version = b"major_version=2\nminor_version=0\nbuild_version=57\n"
        files = {
            "xupertv-app/src/manifest": version + b"icon=pkg:/images/icon_focus_hd.png\n",
            "xupertv-app/src/NOTICE.txt": b"Fixture\n",
            "xupertv-app/src/source/Main.brs": b"sub Main()\nend sub\n",
            "xupertv-lib/src/manifest": version,
            "xupertv-lib/src/components/MainScene.xml": b'<component name="MainScene"/>',
            "xupertv-lib/src/rsc/4d91.dat": b"Kit",
            "xupertv-lib/src/rsc/vod_codecs.json": (
                b'{"4":["same"],"6":["same"]}' if resource_case == "overlap"
                else b'{"4":["first"],"6":["second"]}'
            ),
        }
        files.update({f"xupertv-app/src/images/{asset}": b"Artwork" for asset in assets})
        if resource_case == "empty":
            files["xupertv-app/src/images/icon_focus_hd.png"] = b""
        for relative, raw in files.items():
            path = self.root / relative
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(raw)

    def run_entry(self, revision, *, model_native_python=False, model_status_failure=False,
                  review=False, simulated_merge=False, local_note=None, resource_case=None):
        script = self.root / "build/ci/verify.sh"
        script.parent.mkdir(parents=True)
        script.write_bytes(ENTRY.read_bytes())
        probe = self.root / "python probe"
        probe.write_bytes(
            b"#!/bin/sh\n"
            b'if [ "$2" = .agents/tools/verify.py ] && [ -n "${FIXTURE_REAL_PYTHON:-}" ]; then\n'
            b'    exec "$FIXTURE_REAL_PYTHON" "$@"\n'
            b'elif [ "$2" = -c ]; then\n'
            b"    echo e79c2c9131831bb86ba0aeb19a9bca3dca6f738d\n"
            b"else\n    printf 'python %s\\n' \"$*\"\nfi\n"
        )
        probe.chmod(0o755)
        wrapper = self.root / "build/roku/plan_package.sh"
        wrapper.parent.mkdir(exist_ok=True)
        wrapper.write_bytes(b"#!/bin/sh\n"
                            b'git cat-file blob "HEAD:$CONTRACT" | cmp - "$3" || exit 4\n'
                            b"printf 'plan %s\\n' \"$*\"\n")
        helper = ROOT / "build/ci/python_path.sh"
        if helper.is_file():
            shutil.copyfile(helper, script.with_name(helper.name))
        environment = dict(os.environ, CONTRACT=CONTRACT)
        python = str(probe)
        if resource_case is not None:
            self.install_split_channel(resource_case)
            environment["FIXTURE_REAL_PYTHON"] = sys.executable
            environment["FIXTURE_COMPOSITIONS"] = str(self.root / ".git/compositions.log")
        if model_native_python:
            shell_tools = self.root / "simulated host commands"
            shell_tools.mkdir()
            uname = shell_tools / "uname"
            uname.write_bytes(b"#!/bin/sh\necho MINGW64_NT\n")
            uname.chmod(0o755)
            cygpath = shell_tools / "cygpath"
            cygpath.write_bytes(b'#!/bin/sh\n[ "$1" = -au ] && [ "$2" = -- ] || exit 3\n'
                                b'case "$3" in C:*) printf "%s\\n" "$FIXTURE_SHELL_PYTHON" ;; '
                                b'*) printf "%s\\n" "$3" ;; esac\n')
            cygpath.chmod(0o755)
            environment["PATH"] = str(shell_tools) + os.pathsep + environment["PATH"]
            environment["FIXTURE_SHELL_PYTHON"] = str(probe)
            python = r"C:\Native Python\python.exe"
        if model_status_failure:
            git_dir = self.root / "modeled Git commands"
            git_dir.mkdir()
            git = git_dir / "git"
            git.write_bytes(
                b'#!/bin/sh\n'
                b'if [ "$1" = status ]; then echo "Modeled status error" >&2; exit 17; fi\n'
                b'exec "$FIXTURE_GIT" "$@"\n'
            )
            git.chmod(0o755)
            environment["FIXTURE_GIT"] = shutil.which("git")
            environment["PATH"] = str(git_dir) + os.pathsep + environment["PATH"]
        self.git("add", ".")
        self.git("commit", "-q", "-m", "Add verification fixture")
        self.reviewed_head = self.git("rev-parse", "HEAD")
        if simulated_merge:
            tree = self.git("rev-parse", "HEAD^{tree}")
            merge = self.git("commit-tree", tree, "-p", revision, "-p", self.reviewed_head,
                             "-m", "Simulated platform merge")
            self.git("checkout", "-q", "--detach", merge)
        if local_note is not None:
            self.git("config", "--local", "status.showUntrackedFiles", "no")
            if local_note == "tracked":
                tracked = self.root / CONTRACT
                tracked.write_bytes(tracked.read_bytes() + b" ")
                self.assertNotEqual(self.git("status", "--porcelain"), "")
            else:
                note = "fixture notes/local verification note.txt"
                if local_note == "ignored":
                    with (self.root / ".git/info/exclude").open("a", encoding="utf-8") as rules:
                        rules.write("/" + note + "\n")
                note_path = self.root / note
                note_path.parent.mkdir()
                note_path.write_bytes(b"Local fixture note.\n")
                self.assertEqual(self.git("status", "--porcelain"), "")
        args = [revision, self.reviewed_head] if review else [revision]
        return subprocess.run(
            ["sh", "-c", 'PYTHON="$1"; export PYTHON; shift; sh "$@"', "test",
             python, str(script), *args], cwd=self.root.parent, env=environment,
            capture_output=True, text=True, timeout=20,
        )

    def test_bad_base_is_rejected_before_running_any_check(self):
        self.assertTrue(ENTRY.is_file(), "Missing portable public verification")
        result = self.run_entry("0" * 40)
        self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
        self.assertIn("base", result.stderr.lower())
        self.assertNotIn("python ", result.stdout)

    def test_rejects_an_annotated_tag_object_as_integration_base(self):
        self.git("-c", "tag.gpgSign=false", "tag", "-a", "fixture-base",
                 "-m", "Annotated fixture", self.base)
        tag_oid = self.git("rev-parse", "refs/tags/fixture-base")
        self.assertEqual(self.git("cat-file", "-t", tag_oid), "tag")
        self.assertEqual(self.git("rev-parse", tag_oid + "^{commit}"), self.base)
        result = self.run_entry(tag_oid)
        self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
        self.assertIn("exact Git integration base", result.stderr)
        self.assertNotIn("python ", result.stdout)

    def test_uses_existing_checks_and_never_calls_package(self):
        self.assertTrue(ENTRY.is_file(), "Missing portable public verification")
        result = self.run_entry(self.base)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn(".agents/tools/git_gate.py " + self.base + "..", result.stdout)
        self.assertIn("plan check-plan e79c2c9131831bb86ba0aeb19a9bca3dca6f738d", result.stdout)
        controls = (
            "unittest discover -s .agents/tools/tests -p test_git*.py",
            "unittest discover -s .agents/tools/tests -p test_integrate_bundles.py",
            "unittest discover -s tests/toolchain -p test_windows_node_restore.py",
        )
        for control in controls:
            self.assertIn(control, result.stdout)
            self.assertLess(result.stdout.index(control), result.stdout.index("plan check-plan"))
        self.assertNotIn("plan package ", result.stdout)
        self.assertNotIn("provision.sh ", result.stdout)

    def assert_split_resources(self, case, error=None):
        result = self.run_entry(self.base, resource_case=case)
        transcript = result.stdout + result.stderr
        self.assertEqual((self.root / ".git/compositions.log").read_text().splitlines(),
                         ["compose"], transcript)
        self.assertIn("rutas existentes", result.stdout)
        if error is None:
            self.assertEqual(result.returncode, 0, transcript)
            self.assertIn("kit presente y mapa", result.stdout)
            self.assertIn("plan check-plan ", result.stdout)
        else:
            self.assertNotEqual(result.returncode, 0, transcript)
            self.assertIn(error, result.stderr)
            self.assertNotIn("plan check-plan ", result.stdout)

    def test_split_checkout_checks_structure_and_resources_once(self):
        self.assert_split_resources("matching")

    def test_split_checkout_rejects_empty_manifest_artwork(self):
        self.assert_split_resources("empty", "Recursos vac")

    def test_split_checkout_rejects_overlapping_codec_groups(self):
        self.assert_split_resources("overlap", "Mapa de")

    def test_untracked_note_is_reported_despite_the_local_status_preference(self):
        result = self.run_entry(self.base, local_note="untracked")
        self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
        self.assertIn("Expected a clean checkout", result.stderr)
        self.assertNotIn("python ", result.stdout)
        self.assertNotIn("plan check-plan ", result.stdout)

    def test_tracked_modification_still_blocks_public_verification(self):
        result = self.run_entry(self.base, local_note="tracked")
        self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
        self.assertIn("Expected a clean checkout", result.stderr)
        self.assertNotIn("python ", result.stdout)

    def test_ignored_local_note_does_not_block_public_verification(self):
        result = self.run_entry(self.base, local_note="ignored")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("plan check-plan ", result.stdout)

    def test_pull_request_checks_delta_without_admitting_divergent_integration(self):
        tree = self.git("rev-parse", self.base + "^{tree}")
        target = self.git("commit-tree", tree, "-p", self.base, "-m", "Target advanced")
        result = self.run_entry(target, review=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("git_gate.py " + self.base + ".." + self.reviewed_head, result.stdout)
        self.assertNotIn("git_gate.py " + target, result.stdout)
        self.assertIn("plan check-plan ", result.stdout)

        self.git("checkout", "-q", "--detach", target)
        rejected = subprocess.run(
            ["git", "merge", "--ff-only", self.reviewed_head], cwd=self.root,
            capture_output=True, text=True, timeout=20,
        )
        self.assertNotEqual(rejected.returncode, 0, rejected.stdout + rejected.stderr)
        self.assertEqual(self.git("rev-parse", "HEAD"), target)
        self.assertEqual(self.git("status", "--porcelain"), "")

    def test_pull_request_rejects_platform_merge_checkout(self):
        result = self.run_entry(self.base, review=True, simulated_merge=True)
        self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
        self.assertIn("checkout does not match the exact review head", result.stderr)
        self.assertNotIn("python ", result.stdout)

    def test_pull_request_rejects_unrelated_target(self):
        tree = self.git("rev-parse", self.base + "^{tree}")
        target = self.git("commit-tree", tree, "-m", "Unrelated target")
        result = self.run_entry(target, review=True)
        self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
        self.assertIn("unique common base", result.stderr)
        self.assertNotIn("python ", result.stdout)

    @unittest.skipIf(os.name == "nt", "Linux model of Git Bash conversion")
    def test_uses_a_native_windows_python_path_via_the_shell_converter(self):
        result = self.run_entry(self.base, model_native_python=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("Public verification complete", result.stdout)


    @unittest.skipIf(os.name == "nt", "POSIX fixture for a Git status failure")
    def test_cannot_verify_when_git_status_fails(self):
        result = self.run_entry(self.base, model_status_failure=True)
        self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
        self.assertIn("Cannot verify checkout cleanliness", result.stderr)
        self.assertNotIn("python ", result.stdout)
        self.assertNotIn("Public verification complete", result.stdout)

"""Pruebas de los hooks a través de commit y merge en repositorios desechables."""

import os
from pathlib import Path
import shutil
import sys
import subprocess
from tempfile import TemporaryDirectory
import unittest


ROOT = Path(__file__).resolve().parents[3]
AUTHOR = "Nestor Monroy"
AUTHOR_EMAIL = "46802445+NestorMonroy@users.noreply.github.com"
COMMITTER = "jcg-admin"
COMMITTER_EMAIL = "169318663+jcg-admin@users.noreply.github.com"
BODY = "Keep this temporary Git fixture independent of the product."


@unittest.skipUnless(shutil.which("git") and shutil.which("python3"), "Requires Git and python3")
class StageHookTest(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory(prefix="xpr git hooks ")
        self.addCleanup(directory.cleanup)
        self.repo = Path(directory.name)
        self.empty = self.repo / ".git" / "hooks-disabled-for-fixture"
        self.env = {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
        self.env.update(
            GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1",
            GIT_AUTHOR_NAME=AUTHOR, GIT_AUTHOR_EMAIL=AUTHOR_EMAIL,
            GIT_COMMITTER_NAME=COMMITTER, GIT_COMMITTER_EMAIL=COMMITTER_EMAIL,
        )
        self.git("init", "-q", "-b", "main", expected=0)
        self.empty.mkdir()
        self.git("config", "core.hooksPath", ".githooks", expected=0)
        self.git("config", "core.autocrlf", "true", expected=0)
        self.git("config", "core.ignorecase", "true", expected=0)
        self.git("config", "core.whitespace", "blank-at-eol,blank-at-eof,space-before-tab", expected=0)
        shutil.copy2(ROOT / ".gitattributes", self.repo / ".gitattributes")
        (self.repo / ".githooks").mkdir()
        tools = self.repo / ".agents/tools"
        tools.mkdir(parents=True)
        for name in ("pre-commit", "pre-merge-commit", "commit-msg"):
            if (ROOT / ".githooks" / name).is_file():
                shutil.copy2(ROOT / ".githooks" / name, self.repo / ".githooks" / name)
        for name in ("git_gate.py", "integrate_bundles.py"):
            shutil.copy2(ROOT / ".agents/tools" / name, tools / name)

    def git(self, *args, expected=None, data=None):
        result = subprocess.run(
            ["git", *map(str, args)], cwd=self.repo, env=self.env, input=data,
            capture_output=True, timeout=40, check=False,
        )
        output = (result.stdout + result.stderr).decode("utf-8", "replace")
        if expected is not None:
            self.assertEqual(result.returncode, expected, output)
        return result.returncode, output

    def stage(self, name, data):
        target = self.repo / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
        self.git("add", "--", name, expected=0)
        return target

    def commit(self, subject="Add staged test fixture", *, fixture_only=False):
        config = ("-c", f"core.hooksPath={self.empty}") if fixture_only else ()
        return self.git(*config, "commit", "-qm", subject, "-m", BODY)

    def start(self):
        self.stage("baseline.txt", b"baseline\n")
        status, output = self.commit()
        self.assertEqual(status, 0, output)
        return self.git("rev-parse", "HEAD", expected=0)[1].strip()

    def test_staged_whitespace_rejected_at_initial_commit(self):
        self.stage("first file.txt", b"bad trailing " + b"\r\n")
        status, output = self.commit()
        self.assertNotEqual(status, 0, output)
        self.assertIn("trailing whitespace", output)
        self.assertNotEqual(self.git("rev-parse", "--verify", "HEAD")[0], 0)

    def test_conflict_markers_in_staged_changes_rejected(self):
        old = self.start()
        self.stage("merge candidate.txt", b"<<<<<<< left\ntext\n=======\nright\n>>>>>>> branch\n")
        status, output = self.commit()
        self.assertNotEqual(status, 0, output)
        self.assertIn("conflict marker", output)
        self.assertEqual(self.git("rev-parse", "HEAD")[1].strip(), old)

    def test_red_commit_and_unicode_space_ignore_unstaged_changes(self):
        staged = self.stage("selección válida/test RED.txt", b"intentionally failing test\r\n")
        staged.write_bytes(b"unstaged trailing " + b"\r\n")
        status, output = self.commit("Expose expected RED behavior")
        self.assertEqual(status, 0, output)
        self.assertIn("intentionally failing test", self.git(
            "show", "HEAD:selección válida/test RED.txt", expected=0)[1])
        self.assertIn("unstaged trailing", staged.read_text(encoding="utf-8"))

    def test_partial_commit_uses_the_index_supplied_by_git(self):
        self.start()
        self.stage("other file.txt", b"remains staged " + b"\n")
        (self.repo / "baseline.txt").write_bytes(b"authorized partial change\r\n")
        self.git("commit", "-qm", "Commit only the selected file", "-m", BODY,
                 "--only", "--", "baseline.txt", expected=0)
        self.assertIn("authorized partial change", self.git(
            "show", "HEAD:baseline.txt", expected=0)[1])
        self.assertIn("other file.txt", self.git("diff", "--cached", "--name-only", expected=0)[1])

    def test_casefold_uses_index_even_on_case_insensitive_checkout(self):
        old = self.start()
        self.stage("one", b"fixture\n")
        oid = self.git("rev-parse", ":one", expected=0)[1].strip()
        data = "".join(f"100644 {oid}\t{path}\0" for path in
                       ("Año Uno/primer archivo.txt", "año uno/segundo archivo.txt"))
        self.git("update-index", "-z", "--index-info", data=data.encode("utf-8"), expected=0)
        status, output = self.commit()
        self.assertNotEqual(status, 0, output)
        self.assertIn("casefold collision", output)
        self.assertEqual(self.git("rev-parse", "HEAD")[1].strip(), old)

    def test_rejects_new_brightscript_names_across_owned_routes(self):
        for name in ("xupertv-roku/source/wrongName.brs", "tests/roku/wrong_name.bs",
                     "build/roku-only/node/wrong-name.brs", "doc/examples/Wrong Name.brs",
                     "research/external-not-preserved/Invalid.BS", "tests/roku/42Name.brs",
                     ".agents/workspace/example/frozen_looking.brs", "tests/roku/.brs"):
            with self.subTest(name=name):
                self.stage(name, b"valid source\n")
        status, output = self.commit()
        self.assertNotEqual(status, 0, output)
        self.assertIn("PascalCase", output)
        for filename in ("wrongName.brs", "wrong_name.bs", "wrong-name.brs",
                         "Wrong Name.brs", "Invalid.BS", "42Name.brs", "frozen_looking.brs",
                         "tests/roku/.brs"):
            self.assertIn(filename, output)
        self.assertNotEqual(self.git("rev-parse", "--verify", "HEAD")[0], 0)

    def test_accepts_pascal_case_and_ignores_unstaged_brightscript(self):
        self.stage("xupertv-roku/source/MediaSource.brs", b"valid source\n")
        self.stage("tests/roku/MediaSourceTests.bs", b"valid source\n")
        unstaged = self.repo / "tests/roku/unstaged_test.brs"
        unstaged.write_bytes(b"not staged\n")
        self.git("add", "--intent-to-add", "--", unstaged.relative_to(self.repo).as_posix(),
                 expected=0)
        status, output = self.commit()
        self.assertEqual(status, 0, output)

    def test_legacy_path_can_be_edited_deleted_or_renamed_to_pascal_case(self):
        original = "tests/roku/legacy_name.brs"
        removed = "tests/roku/old_fixture.bs"
        self.stage(original, b"legacy source\n")
        self.stage(removed, b"legacy source\n")
        self.assertEqual(self.commit(fixture_only=True)[0], 0)
        self.stage(original, b"corrected source\n")
        self.git("rm", "--", removed, expected=0)
        status, output = self.commit()
        self.assertEqual(status, 0, output)
        self.git("mv", "--", original, "tests/roku/LegacyName.brs", expected=0)
        status, output = self.commit()
        self.assertEqual(status, 0, output)

    def test_case_only_rename_checks_new_index_path(self):
        original = "tests/roku/TaskProbe.brs"
        temporary = "tests/roku/staged_temporary"
        destination = "tests/roku/taskProbe.brs"
        self.stage(original, b"valid source\n")
        old = self.commit()
        self.assertEqual(old[0], 0, old[1])
        self.git("mv", "--", original, temporary, expected=0)
        self.git("mv", "--", temporary, destination, expected=0)
        self.assertIn(destination, self.git("diff", "--cached", "--name-only")[1])
        status, output = self.commit()
        self.assertNotEqual(status, 0, output)
        self.assertIn("PascalCase", output)
        self.assertIn(destination, output)

    def test_brightscript_name_check_rejects_malformed_git_records(self):
        command = ("import sys; sys.path.insert(0, '.agents/tools'); "
                   "from git_gate import check_brightscript_names; "
                   "check_brightscript_names(sys.stdin.buffer.read())")
        for raw in (b"TaskProbe.brs", b"\0TaskProbe.brs\0", b"TaskProbe.brs\0\0"):
            with self.subTest(raw=raw):
                result = subprocess.run([sys.executable, "-B", "-c", command],
                                        cwd=self.repo, input=raw, env=self.env,
                                        capture_output=True, timeout=20)
                self.assertNotEqual(result.returncode, 0, result.stdout + result.stderr)
                self.assertIn(b"Malformed staged Git path records", result.stderr)

    def test_commit_msg_tim_pope_still_runs(self):
        old = self.start()
        self.stage("valid.txt", b"valid\n")
        status, output = self.commit("fix: use a prohibited subject.")
        self.assertNotEqual(status, 0, output)
        self.assertIn("Conventional Commits", output)
        self.assertEqual(self.git("rev-parse", "HEAD")[1].strip(), old)

    def test_real_subject_without_body_requires_active_commit_msg_and_range_gate(self):
        base = self.start()
        subject = "Trace versioned delivery and qualification"
        self.stage("release-fixture.txt", b"fixture\n")
        result = self.git("commit", "-qm", subject)
        self.assertNotEqual(result[0], 0, result[1])
        self.assertIn("Falta el cuerpo explicativo", result[1])
        self.assertEqual(self.git("rev-parse", "HEAD", expected=0)[1].strip(), base)

        # Una copia que sólo tiene .sample no activa hooks versionados.
        self.git("config", "--unset", "core.hooksPath", expected=0)
        self.git("commit", "-qm", subject, expected=0)
        invalid = self.git("rev-parse", "HEAD", expected=0)[1].strip()
        self.git("config", "core.hooksPath", ".githooks", expected=0)
        self.stage("later.txt", b"later\n")
        status, output = self.commit("Record a subsequent valid change")
        self.assertEqual(status, 0, output)
        gate = subprocess.run(
            [sys.executable, "-B", ".agents/tools/git_gate.py", base + "..HEAD"],
            cwd=self.repo, env=self.env, capture_output=True, timeout=20,
        )
        self.assertEqual(gate.returncode, 1, gate.stdout + gate.stderr)
        self.assertIn(invalid.encode() + b" Falta el cuerpo explicativo", gate.stdout)

    def test_pre_merge_commit_reuses_staged_check(self):
        old = self.start()
        self.git("checkout", "-qb", "feature", expected=0)
        self.stage("feature file.txt", b"invalid line " + b"\n")
        status, output = self.commit(fixture_only=True)
        self.assertEqual(status, 0, output)
        self.git("checkout", "-q", "main", expected=0)
        status, output = self.git("merge", "--no-ff", "-m", "Merge feature", "-m", BODY, "feature")
        self.assertNotEqual(status, 0, output)
        self.assertIn("trailing whitespace", output)
        self.assertEqual(self.git("rev-parse", "HEAD")[1].strip(), old)

    def test_pre_merge_commit_preserves_valid_merge(self):
        self.start()
        self.git("checkout", "-qb", "feature", expected=0)
        self.stage("documentación futura.txt", b"valid\n")
        status, output = self.commit()
        self.assertEqual(status, 0, output)
        self.git("checkout", "-q", "main", expected=0)
        self.git("merge", "--no-ff", "-m", "Merge valid feature", "-m", BODY, "feature", expected=0)
        self.assertEqual(len(self.git("rev-list", "--parents", "-1", "HEAD")[1].split()), 3)


if __name__ == "__main__":
    unittest.main()

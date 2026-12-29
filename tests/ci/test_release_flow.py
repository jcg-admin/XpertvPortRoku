"""Prueba preparación y plan sin paquete, etiquetas ni GitHub."""

from hashlib import sha256
import json
import os
import sys
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "build/ci"))
sys.path.insert(0, str(ROOT / ".agents/tools"))
import github_rest
import release_plan

WORKFLOW = ".github/workflows/verify.yml"
TEST_REF = "/git/ref/heads/test"
MANIFESTS = ("xupertv-app/src/manifest", "xupertv-lib/src/manifest")


@unittest.skipUnless(shutil.which("git") and shutil.which("sh"), "Requires Git and sh")
class ReleaseFlowTest(unittest.TestCase):
    def setUp(self):
        temporary = TemporaryDirectory(prefix="release flow ")
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        self.git("init", "-q")
        self.git("config", "user.name", "Fixture User")
        self.git("config", "user.email", "fixture@example.test")
        self.git("config", "core.autocrlf", "false")
        for source in ("build/ci/release.sh", "build/ci/release_plan.py",
                       "build/ci/python_path.sh"):
            dest = self.root / source
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / source, dest)
        for path in MANIFESTS:
            manifest = self.root / path
            manifest.parent.mkdir(parents=True, exist_ok=True)
            manifest.write_bytes(b"title=Fixture\r\nmajor_version=2\r\n"
                                 b"minor_version=0\r\nbuild_version=57\r\n")
        (self.root / "CHANGELOG.rst").write_bytes(
            b"Changes\n=======\n\nUnreleased\n----------\n\n* Fixture\n")
        self.git("add", ".")
        self.git("commit", "-qm", "Fixture")
        self.head = self.git("rev-parse", "HEAD")

    def git(self, *args):
        return subprocess.check_output(["git", *args], cwd=self.root, text=True).strip()

    def run_release(self, *args):
        return subprocess.run(
            ["sh", "build/ci/release.sh", *args], cwd=self.root,
            text=True, capture_output=True, timeout=20,
        )

    def test_canary_and_stable_plans_do_not_create_refs_or_files(self):
        for lane in ("canary", "stable"):
            result = self.run_release("plan", lane, self.head, "2.0.57")
            self.assertEqual(result.returncode, 0, result.stderr)
            report = json.loads(result.stdout)
            self.assertEqual(report["revision"], self.head)
            self.assertEqual(report["version"], "2.0.57")
            self.assertEqual(report["publication"], "NOT_AUTHORIZED")
            self.assertFalse(report["tag_created"])
            self.assertEqual(report["product_build"], "NOT_RUN")
        self.assertEqual(self.git("tag", "--list"), "")
        self.assertEqual(self.git("status", "--porcelain"), "")

    def saved_canary(self):
        result = self.run_release("plan", "canary", self.head)
        self.assertEqual(result.returncode, 0, result.stderr)
        temporary = TemporaryDirectory(prefix="release evidence ")
        self.addCleanup(temporary.cleanup)
        report = Path(temporary.name) / "canary.json"
        report.write_bytes(result.stdout.encode("utf-8"))
        return report

    def test_check_promotion_matches_exact_canary_without_authorizing_release(self):
        report = self.saved_canary()
        result = self.run_release("check-promotion", self.head, str(report))
        self.assertEqual(result.returncode, 0, result.stderr)
        verdict = json.loads(result.stdout)
        self.assertTrue(verdict["source_plan_matches"])
        self.assertEqual(verdict["canary_plan_sha256"], sha256(report.read_bytes()).hexdigest())
        self.assertEqual(verdict["stable_plan"], json.loads(
            self.run_release("plan", "stable", self.head).stdout
        ))
        self.assertEqual(verdict["stable_plan"]["publication"], "NOT_AUTHORIZED")
        self.assertEqual(verdict["stable_plan"]["qualification"], "NOT_EVALUATED")
        self.assertEqual(self.git("tag", "--list"), "")
        self.assertEqual(self.git("status", "--porcelain"), "")

    def test_check_promotion_rejects_changed_canary_evidence(self):
        report = self.saved_canary()
        original = report.read_bytes()
        changed = json.loads(original)
        for key, bad in (("tree", "0" * 40), ("qualification", "PASS"),
                         ("tag_created", 0), ("channel", "stable")):
            with self.subTest(key=key):
                report.write_text(json.dumps(changed | {key: bad}), encoding="utf-8")
                result = self.run_release("check-promotion", self.head, str(report))
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("Canary plan does not match", result.stderr)
                self.assertEqual(result.stdout, "")
        report.write_bytes(b'{"channel":"stable",' + original.lstrip()[1:])
        result = self.run_release("check-promotion", self.head, str(report))
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Duplicate canary field", result.stderr)

    def test_check_promotion_rejects_same_tree_at_a_different_revision(self):
        report = self.saved_canary()
        self.git("commit", "--allow-empty", "-qm", "Later")
        later = self.git("rev-parse", "HEAD")
        self.assertEqual(self.git("rev-parse", "HEAD^{tree}"),
                         self.git("rev-parse", f"{self.head}^{{tree}}"))
        result = self.run_release("check-promotion", later, str(report))
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Canary plan does not match", result.stderr)

    def test_changelog_drafts_an_exact_range_independent_of_checkout(self):
        self.git("switch", "-qc", "candidate")
        self.git("commit", "--allow-empty", "-qm", "Keep candidate commit")
        first = self.git("rev-parse", "HEAD")
        self.git("switch", "-qc", "topic", self.head)
        self.git("commit", "--allow-empty", "-qm", "Integrate topic commit")
        topic = self.git("rev-parse", "HEAD")
        self.git("switch", "-q", "candidate")
        self.git("merge", "--no-ff", "-qm", "Merge topic into candidate", "topic")
        candidate = self.git("rev-parse", "HEAD")
        self.git("switch", "-q", "--detach", self.head)
        changelog = self.root / "CHANGELOG.rst"
        changelog.write_bytes(b"Uncommitted input is not release evidence")
        before = self.git("status", "--porcelain")
        result = self.run_release("draft-changelog", self.head, candidate)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, self.run_release(
            "draft-changelog", self.head, candidate
        ).stdout)
        draft = json.loads(result.stdout)
        self.assertEqual(draft["baseline"], self.head)
        self.assertEqual(draft["candidate"], candidate)
        self.assertEqual(draft["order"], "commit_oid_ascending")
        self.assertEqual(draft["status"], "DRAFT")
        subjects = {
            first: "Keep candidate commit", topic: "Integrate topic commit",
            candidate: "Merge topic into candidate",
        }
        self.assertEqual(draft["commits"], [
            {"commit": oid, "subject": subjects[oid]} for oid in sorted(subjects)
        ])
        self.assertEqual(self.git("tag", "--list"), "")
        self.assertEqual(self.git("status", "--porcelain"), before)
        self.assertEqual(changelog.read_bytes(), b"Uncommitted input is not release evidence")

    def test_changelog_rejects_short_empty_or_reversed_ranges(self):
        self.git("commit", "--allow-empty", "-qm", "Later")
        candidate = self.git("rev-parse", "HEAD")
        for base, head, reason in (
            (self.head[:8], candidate, "Expected exact baseline and candidate commits"),
            (candidate, candidate, "Expected a strict ancestral baseline"),
            (candidate, self.head, "Expected a strict ancestral baseline"),
        ):
            with self.subTest(base=base, head=head):
                result = self.run_release("draft-changelog", base, head)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(reason, result.stderr)
                self.assertEqual(result.stdout, "")

    def test_rehearsal_binds_existing_canary_plan_and_changelog(self):
        self.git("commit", "--allow-empty", "-qm", "Review canary")
        candidate = self.git("rev-parse", "HEAD")
        result = self.run_release("rehearse", self.head, candidate)
        self.assertEqual(result.returncode, 0, result.stderr)
        report = json.loads(result.stdout)
        self.assertEqual(report["schema"], "xpr_release_rehearsal_v1")
        self.assertEqual(report["canary_plan"], json.loads(
            self.run_release("plan", "canary", candidate).stdout
        ))
        self.assertEqual(report["changelog_draft"], json.loads(
            self.run_release("draft-changelog", self.head, candidate).stdout
        ))
        temporary = TemporaryDirectory(prefix="release rehearsal ")
        self.addCleanup(temporary.cleanup)
        evidence = Path(temporary.name) / "rehearsal.json"
        evidence.write_bytes(result.stdout.encode("utf-8"))
        checked = self.run_release("check-promotion", candidate, str(evidence), self.head)
        self.assertEqual(checked.returncode, 0, checked.stderr)
        verdict = json.loads(checked.stdout)
        self.assertEqual(verdict["rehearsal_sha256"], sha256(evidence.read_bytes()).hexdigest())
        self.assertEqual(verdict["stable_plan"]["publication"], "NOT_AUTHORIZED")
        self.assertEqual(verdict["stable_plan"]["qualification"], "NOT_EVALUATED")
        self.assertEqual(self.git("tag", "--list"), "")
        self.assertEqual(self.git("status", "--porcelain"), "")

    def test_rehearsal_rejects_substituted_baseline_and_notes(self):
        self.git("commit", "--allow-empty", "-qm", "Alternative baseline")
        different = self.git("rev-parse", "HEAD")
        self.git("commit", "--allow-empty", "-qm", "Review canary")
        candidate = self.git("rev-parse", "HEAD")
        temporary = TemporaryDirectory(prefix="release rehearsal ")
        self.addCleanup(temporary.cleanup)
        evidence = Path(temporary.name) / "rehearsal.json"
        original = self.run_release("rehearse", self.head, candidate)
        self.assertEqual(original.returncode, 0, original.stderr)
        for payload in (self.run_release("rehearse", different, candidate).stdout,
                        original.stdout.replace("Review canary", "Injected release note")):
            with self.subTest(payload=payload):
                evidence.write_bytes(payload.encode("utf-8"))
                checked = self.run_release("check-promotion", candidate, str(evidence), self.head)
                self.assertNotEqual(checked.returncode, 0)
                self.assertIn("Rehearsal does not match", checked.stderr)
                self.assertEqual(checked.stdout, "")
        evidence.write_bytes(original.stdout.encode("utf-8"))
        bare_check = self.run_release("check-promotion", candidate, str(evidence))
        self.assertNotEqual(bare_check.returncode, 0)
        self.assertIn("Canary plan does not match", bare_check.stderr)

    def hosted_fixture(self):
        baseline = self.head
        workflow = self.root / WORKFLOW
        workflow.parent.mkdir(parents=True)
        workflow.write_bytes(b"name: Fixture public verification\n")
        self.git("add", WORKFLOW)
        self.git("commit", "-qm", "Review exact candidate")
        candidate = self.git("rev-parse", "HEAD")
        temporary = TemporaryDirectory(prefix="hosted rehearsal ")
        self.addCleanup(temporary.cleanup)
        evidence = Path(temporary.name) / "review.json"
        result = self.run_release("rehearse", baseline, candidate)
        self.assertEqual(result.returncode, 0, result.stderr)
        evidence.write_bytes(result.stdout.encode("utf-8"))
        ref = {"ref": "refs/heads/test",
               "object": {"type": "commit", "sha": candidate}}
        repository = {"full_name": "jcg-admin/XpertvPortRoku"}
        run = {
            "id": 17, "run_attempt": 2, "head_branch": "test",
            "head_sha": candidate, "event": "push",
            "status": "completed", "conclusion": "success", "path": WORKFLOW,
            "repository": repository, "head_repository": repository,
        }
        changes = self.git("status", "--porcelain")
        previous = Path.cwd()
        os.chdir(self.root)
        self.addCleanup(os.chdir, previous)
        return baseline, candidate, evidence, ref, run, changes

    def test_hosted_review_binds_exact_test_push_to_rehearsal(self):
        baseline, candidate, evidence, ref, run, changes = self.hosted_fixture()
        with patch.object(github_rest, "github_api",
                          side_effect=[ref, {"workflow_runs": [run]}, ref]) as api:
            verdict = release_plan.review(baseline, candidate, evidence)
        endpoint = ("/actions/workflows/verify.yml/runs?branch=test&event=push"
                    f"&head_sha={candidate}&per_page=1")
        self.assertEqual([call.args for call in api.call_args_list],
                         [(TEST_REF,), (endpoint,), (TEST_REF,)])
        self.assertEqual(verdict["rehearsal_sha256"], sha256(evidence.read_bytes()).hexdigest())
        self.assertEqual(verdict["hosted_verification"]["run_id"], 17)
        self.assertEqual(verdict["hosted_verification"]["run_attempt"], 2)
        self.assertEqual(verdict["hosted_verification"]["candidate"], candidate)
        self.assertEqual(verdict["hosted_verification"]["workflow_sha256"],
                         sha256((self.root / WORKFLOW).read_bytes()).hexdigest())
        self.assertEqual(verdict["stable_plan"]["publication"], "NOT_AUTHORIZED")
        self.assertEqual(verdict["stable_plan"]["qualification"], "NOT_EVALUATED")
        self.assertEqual(verdict["stable_plan"]["product_build"], "NOT_RUN")
        self.assertEqual(self.git("tag", "--list"), "")
        self.assertEqual(self.git("status", "--porcelain"), changes)

    def test_hosted_review_rejects_unrelated_or_failed_latest_run(self):
        baseline, candidate, evidence, ref, run, _ = self.hosted_fixture()
        variants = [[], [run, run], [None]]
        for key, invalid in (
            ("id", True), ("run_attempt", 0), ("status", "in_progress"),
            ("conclusion", "cancelled"), ("head_branch", "develop"),
            ("event", "pull_request"), ("head_sha", baseline), ("path", "wrong.yml"),
            ("repository", {"full_name": "other/XpertvPortRoku"}),
            ("head_repository", {"full_name": "other/XpertvPortRoku"}),
        ):
            variants.append([run | {key: invalid}])
        for observed in variants:
            with self.subTest(observed=observed), patch.object(
                    github_rest, "github_api",
                    side_effect=[ref, {"workflow_runs": observed}, ref]) as api:
                with self.assertRaises(ValueError):
                    release_plan.review(baseline, candidate, evidence)
                self.assertEqual(api.call_count, 2)

    def test_hosted_review_rejects_moving_test_and_tampered_evidence(self):
        baseline, candidate, evidence, ref, run, _ = self.hosted_fixture()
        mismatch = ref | {"object": {"type": "commit", "sha": baseline}}
        for responses in ([mismatch], [ref, {"workflow_runs": [run]}, mismatch]):
            with self.subTest(responses=responses), patch.object(
                    github_rest, "github_api", side_effect=responses) as api:
                with self.assertRaisesRegex(ValueError, "test does not identify"):
                    release_plan.review(baseline, candidate, evidence)
                self.assertEqual(api.call_count, len(responses))
        evidence.write_bytes(evidence.read_bytes().replace(
            b"Review exact candidate", b"Injected notes"))
        with patch.object(github_rest, "github_api") as api:
            with self.assertRaisesRegex(ValueError, "Rehearsal does not match"):
                release_plan.review(baseline, candidate, evidence)
            api.assert_not_called()

    def test_hosted_rest_reads_only_a_fixed_repository(self):
        candidate = "a" * 40
        paths = (TEST_REF,
                 "/actions/workflows/verify.yml/runs?branch=test&event=push"
                 f"&head_sha={candidate}&per_page=1")
        with patch.dict(os.environ, {"XPR_GITHUB_TOKEN": ""}), patch.object(
                github_rest, "build_opener") as opener:
            response = opener.return_value.open.return_value.__enter__.return_value
            response.read.return_value = b"{}"
            for endpoint in paths:
                self.assertEqual(github_rest.github_api(endpoint), {})
                request = opener.return_value.open.call_args.args[0]
                self.assertEqual(request.get_method(), "GET")
                self.assertEqual(request.full_url, github_rest.API_ROOT + endpoint)
                self.assertIsNone(request.get_header("Authorization"))
            opener.reset_mock()
            for endpoint in ("/git/ref/heads/main", paths[1].replace("push", "pull_request"),
                             paths[1].replace("per_page=1", "per_page=2")):
                with self.assertRaises(ValueError):
                    github_rest.github_api(endpoint)
            opener.assert_not_called()

    def test_rejects_mismatch_existing_tag_and_dirty_checkout(self):
        self.assertNotEqual(self.run_release("plan", "stable", self.head, "2.0.58").returncode, 0)
        self.git("commit", "--allow-empty", "-qm", "Later")
        later = self.git("rev-parse", "HEAD")
        self.git("tag", "v2.0.57", self.head)
        self.assertNotEqual(self.run_release("plan", "stable", later).returncode, 0)
        (self.root / "unknown").touch()
        self.assertNotEqual(self.run_release("plan", "canary", later).returncode, 0)

    def test_prepare_updates_exact_pair_and_notes_without_commit(self):
        self.git("switch", "-qc", "release/2.0.58")
        result = self.run_release("prepare", "2.0.58")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.git("rev-parse", "HEAD"), self.head)
        self.assertEqual(set(self.git("diff", "--name-only").splitlines()),
                         {*MANIFESTS, "CHANGELOG.rst"})
        for path in MANIFESTS:
            self.assertEqual((self.root / path).read_bytes(),
                             b"title=Fixture\r\nmajor_version=2\r\n"
                             b"minor_version=0\r\nbuild_version=58\r\n")
        self.assertIn(b"2.0.58\n------\n\n* Fixture", (self.root / "CHANGELOG.rst").read_bytes())
        self.assertEqual(self.git("tag", "--list"), "")

    def test_prepare_rejects_wrong_branch_and_nonincrement(self):
        self.assertNotEqual(self.run_release("prepare", "2.0.58").returncode, 0)
        self.git("switch", "-qc", "release/2.0.57")
        self.assertNotEqual(self.run_release("prepare", "2.0.57").returncode, 0)
        self.assertEqual(self.git("status", "--porcelain"), "")

    def test_plan_rejects_inconsistent_manifest_versions(self):
        manifest = self.root / MANIFESTS[1]
        manifest.write_bytes(manifest.read_bytes().replace(b"=57", b"=58"))
        self.git("add", MANIFESTS[1])
        self.git("commit", "-qm", "Change library only")
        result = self.run_release("plan", "canary", self.git("rev-parse", "HEAD"))
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("versions differ", result.stderr)

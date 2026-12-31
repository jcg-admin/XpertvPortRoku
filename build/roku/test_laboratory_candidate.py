"""Una propuesta no sustituye el perfil revisado ni una admisión del Gate."""

import json
import os
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
import subprocess
import sys
from unittest.mock import patch

from laboratory_candidate import CANDIDATE, git, read_external_candidate, validate_candidate
from laboratory_profiles import select_laboratory


class LaboratoryCandidateTests(unittest.TestCase):
    def setUp(self):
        self.record = json.loads(CANDIDATE.read_bytes())
        self.revision = self.record["source_revision"]

    def test_exact_source_is_only_a_proposal(self):
        result = validate_candidate(self.record, self.revision, git)
        self.assertEqual(result["ancestry"], "PASS")
        self.assertEqual(result["baseline"], "NOT_RUN")
        self.assertEqual(result["admission"], "NOT_GRANTED")
        with self.assertRaisesRegex(ValueError, "Unqualified or pending"):
            select_laboratory(self.revision)

    def test_rejects_different_or_abbreviated_revision(self):
        for revision in (self.revision[:8], "f" * 40, None):
            with self.subTest(revision=revision), self.assertRaises(ValueError):
                validate_candidate(self.record, revision, git)

    def test_rejects_authority_and_recipe_injection(self):
        for changes in ({"status": "APPROVED"}, {"admission": {"revision": self.revision}},
                        {"qualification_scope": "arbitrary-script"}, {"baseline_sha256": "a" * 64}):
            with self.subTest(changes=changes), self.assertRaises(ValueError):
                validate_candidate(self.record | changes, self.revision, git)

    def test_rejects_unrelated_or_missing_history(self):
        def divergent(*args):
            if args[0] == "merge-base":
                raise ValueError("Not an ancestor")
            return args[-1].removesuffix("^{commit}").encode()
        with self.assertRaisesRegex(ValueError, "Not an ancestor"):
            validate_candidate(self.record, self.revision, divergent)
        with self.assertRaises(subprocess.CalledProcessError):
            validate_candidate(self.record | {"comparison_revision": "f" * 40}, self.revision, git)

    def test_rejects_wrong_baseline_bytes(self):
        with TemporaryDirectory() as directory:
            baseline = Path(directory) / "baseline.zip"
            baseline.write_bytes(b"not the qualified package")
            with self.assertRaisesRegex(ValueError, "SHA-256"):
                validate_candidate(self.record, self.revision, git, baseline)

    def test_external_candidate_can_pin_a_distinct_existing_commit(self):
        with TemporaryDirectory() as directory:
            candidate = Path(directory) / "candidate.json"
            revision = git("rev-parse", "HEAD^{commit}").strip().decode()
            candidate.write_text(json.dumps(self.record | {"source_revision": revision}))
            result = validate_candidate(read_external_candidate(candidate), revision, git)
            self.assertEqual(result["revision"], revision)
            self.assertEqual(result["admission"], "NOT_GRANTED")

    def test_external_candidate_rejects_nonregular_and_indirect_inputs(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            candidate = root / "candidate.json"
            candidate.write_text(json.dumps(self.record))
            link = root / "link.json"
            link.symlink_to(candidate)
            for invalid in (link, root, Path("candidate.json"), CANDIDATE):
                with self.subTest(path=invalid), self.assertRaises((ValueError, OSError)):
                    read_external_candidate(invalid)

    def test_external_candidate_rejects_oversize_duplicate_and_injected_authority(self):
        with TemporaryDirectory() as directory:
            candidate = Path(directory) / "candidate.json"
            candidate.write_bytes(b" " * 16385)
            with self.assertRaises(ValueError):
                read_external_candidate(candidate)
            candidate.write_text(json.dumps(self.record)[:-1] + ', "status":"APPROVED"}')
            with self.assertRaisesRegex(ValueError, "Duplicate"):
                read_external_candidate(candidate)
            candidate.write_text(json.dumps(self.record | {"admission": True}))
            with self.assertRaises(ValueError):
                validate_candidate(read_external_candidate(candidate), self.revision, git)

    def test_git_ignores_external_repository_and_graft_environment(self):
        with TemporaryDirectory() as directory:
            alternate = Path(directory) / "wrong-repo"
            subprocess.run(["git", "init", "-q", str(alternate)], check=True)
            graft = Path(directory) / "grafts"
            graft.write_text(self.revision + "\n")
            with patch.dict(os.environ, {"GIT_DIR": str(alternate / ".git"),
                                         "GIT_WORK_TREE": str(alternate),
                                         "GIT_GRAFT_FILE": str(graft),
                                         "GIT_NO_REPLACE_OBJECTS": "0",
                                         "GIT_NO_LAZY_FETCH": "0",
                                         "GIT_CONFIG_COUNT": "1",
                                         "GIT_CONFIG_KEY_0": "core.bare",
                                         "GIT_CONFIG_VALUE_0": "true"}):
                self.assertEqual(validate_candidate(self.record, self.revision, git)["ancestry"], "PASS")
                self.assertEqual(git("rev-parse", "--show-toplevel").strip().decode(),
                                 str(CANDIDATE.parents[2]))

    def test_proposal_cli_outputs_only_validated_unadmitted_manifest(self):
        revision = git("rev-parse", "HEAD^{commit}").strip().decode()
        comparison = self.record["comparison_revision"]
        result = subprocess.run(
            [sys.executable, "-B", str(CANDIDATE.with_name("laboratory_candidate.py")),
             "--revision", revision, "--propose", "--comparison", comparison],
            capture_output=True, text=True, check=True,
        )
        proposal = json.loads(result.stdout)
        self.assertEqual(proposal, self.record | {
            "source_revision": revision, "comparison_revision": comparison,
        })
        self.assertEqual(validate_candidate(proposal, revision, git)["admission"], "NOT_GRANTED")

    def test_proposal_cli_rejects_missing_or_unrelated_comparison(self):
        script = CANDIDATE.with_name("laboratory_candidate.py")
        revision = git("rev-parse", "HEAD^{commit}").strip().decode()
        for options in (
            ["--propose"],
            ["--comparison", self.revision],
            ["--propose", "--comparison", revision],
            ["--propose", "--comparison", self.revision[:8]],
            ["--propose", "--comparison", "f" * 40],
            ["--propose", "--comparison", self.revision, "--candidate", str(CANDIDATE)],
        ):
            with self.subTest(options=options):
                result = subprocess.run(
                    [sys.executable, "-B", str(script), "--revision", revision, *options],
                    capture_output=True, text=True,
                )
                self.assertNotEqual(result.returncode, 0)
                self.assertEqual(result.stdout, "")

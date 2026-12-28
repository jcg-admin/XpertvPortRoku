"""Prueba preparación y denegación sin empaquetar ni desplegar."""

import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

SCRIPT = Path(__file__).resolve().with_name("plan_package.sh")
ROOT = SCRIPT.parents[2]

CONTRACT_PATH = (".agents/workspace/build-engineering/runs/coord-roku-lab-preflight/"
                 "corrected-source/first-construction-for-review.json")


@unittest.skipUnless(shutil.which("sh") and shutil.which("mktemp"),
                     "Requires a POSIX shell and mktemp")
class PlanPackageTest(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory(prefix="roku package plan ")
        self.addCleanup(temp.cleanup)
        self.work = Path(temp.name).resolve()
        self.env = dict(os.environ, TMPDIR=str(self.work), PYTHON=sys.executable)
        self.revision = subprocess.check_output(
            ["git", "-C", str(ROOT), "rev-parse", "--verify", "HEAD"],
            text=True, timeout=15,
        ).strip()

    def invoke(self, *args, **environment):
        return subprocess.run(
            ["sh", SCRIPT.as_posix(), *args], cwd=self.work, env=self.env | environment,
            capture_output=True, text=True, timeout=45,
        )

    @unittest.skipIf(os.name == "nt", "Linux model of Git Bash temporary paths")
    def test_plan_normalizes_native_temporary_directory(self):
        tools = self.work / "fake host tools"
        tools.mkdir()
        uname = tools / "uname"
        uname.write_bytes(b"#!/bin/sh\necho MINGW64_NT\n")
        uname.chmod(0o755)
        cygpath = tools / "cygpath"
        cygpath.write_bytes(b'#!/bin/sh\n[ "$1" = -au ] && [ "$2" = -- ] || exit 3\n'
                            b'printf "%s\\n" "$WORK"\n')
        cygpath.chmod(0o755)
        revision = self.contract()["revision"]
        result = self.invoke("plan", revision,
                             TMPDIR=r"D:\native temp", WORK=str(self.work),
                             PATH=str(tools) + os.pathsep + os.environ["PATH"])
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(json.loads(result.stdout)["source_revision"], revision)
        self.assertEqual(list(self.work.iterdir()), [tools])

    def test_plan_shell_wrapper_keeps_lf_on_crlf_checkouts(self):
        attrs = subprocess.check_output(
            ["git", "-C", str(ROOT), "check-attr", "eol", "--", "build/roku/plan_package.sh"],
            text=True, timeout=15,
        )
        self.assertEqual(attrs.strip(), "build/roku/plan_package.sh: eol: lf")

    def test_plan_stages_and_cleans_only_temporary_sources(self):
        revision = self.contract()["revision"]
        first = self.invoke("plan", revision)
        second = self.invoke("plan", revision)
        self.assertEqual(first.returncode, 0, first.stderr)
        self.assertEqual(second.returncode, 0, second.stderr)
        self.assertEqual(first.stdout, second.stdout)
        receipt = json.loads(first.stdout)
        self.assertEqual(receipt["source_revision"], revision)
        self.assertIn("NOTICE.txt", receipt["files"])
        self.assertFalse(receipt["package_generated"])
        self.assertEqual(receipt["native"], "NOT_RUN")
        self.assertEqual(list(self.work.iterdir()), [])

    def test_plan_rejects_canonical_bootstrap_without_leaving_output(self):
        entry = subprocess.check_output(
            ["git", "-C", str(ROOT), "show", f"{self.revision}:xupertv-app/src/source/Main.brs"],
            timeout=15,
        )
        self.assertIn(b'screen.CreateScene("BootstrapScene")', entry)
        result = self.invoke("plan", self.revision)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(result.stdout, "")
        self.assertIn("Embedded BootstrapScene entry cannot be staged by the flat owned profile",
                      result.stderr)
        self.assertEqual(list(self.work.iterdir()), [])

    def test_open_and_recovery_share_transport_locator(self):
        owned_lib = ROOT / "xupertv-lib/src"
        root = owned_lib if owned_lib.is_dir() else ROOT / "xupertv-roku"
        player = (root / "components/VideoPlayer/VideoPlayer.brs").read_text(encoding="utf-8")
        transport = (root / "components/VideoPlayer/hls/LiveManifestTransport.brs").read_text(
            encoding="utf-8")
        wiring = (root / "components/VideoPlayer/VideoPlayer.xml").read_text(encoding="utf-8")
        self.assertIn('uri="pkg:/components/VideoPlayer/hls/LiveManifestTransport.brs"', wiring)
        self.assertEqual(player.count("= LiveProxyPlaybackUrl()"), 2)
        self.assertIn("PlayUrl(LiveProxyPlaybackUrl(), m.streamHeaders)", transport)
        self.assertEqual(transport.count("function LiveProxyPlaybackUrl()"), 1)
        self.assertNotIn("/live.m3u8", player)

    def contract(self):
        raw = subprocess.check_output(
            ["git", "-C", str(ROOT), "cat-file", "blob", f"{self.revision}:{CONTRACT_PATH}"],
            timeout=15,
        )
        self.assertEqual(hashlib.sha256(raw).hexdigest(),
                         "5ae38a26f83ddfcc0c4ffe7fa3b21d2b7e8908f4a89774ad242a5bedb18703d8")
        return json.loads(raw)

    def test_contract_fixture_uses_raw_git_bytes_not_worktree(self):
        raw = subprocess.check_output(
            ["git", "-C", str(ROOT), "cat-file", "blob", f"{self.revision}:{CONTRACT_PATH}"],
            timeout=15,
        )
        fixture = self.work / CONTRACT_PATH
        fixture.parent.mkdir(parents=True)
        fixture.write_bytes(raw)

        def git(*args):
            return subprocess.check_output(
                ["git", "-C", str(self.work), "-c", "core.autocrlf=false",
                 "-c", "core.hooksPath=/dev/null", "-c", "commit.gpgsign=false",
                 "-c", "user.name=Fixture", "-c", "user.email=fixture@example.invalid", *args],
                stderr=subprocess.PIPE, timeout=15,
            )

        git("init", "-q")
        git("add", "--", CONTRACT_PATH)
        git("commit", "-qm", "Install fixture")
        with patch(__name__ + ".ROOT", self.work):
            self.revision = git("rev-parse", "HEAD").decode("ascii").strip()
            crlf = raw.replace(b"\n", b"\r\n")
            self.assertNotEqual(crlf, raw)
            fixture.write_bytes(crlf)
            self.assertEqual(self.contract(), json.loads(raw))

            # El JSON sigue siendo válido, pero la identidad del blob cambió.
            fixture.write_bytes(raw + b" ")
            git("add", "--", CONTRACT_PATH)
            git("commit", "-qm", "Alter fixture bytes")
            self.revision = git("rev-parse", "HEAD").decode("ascii").strip()
            with self.assertRaises(AssertionError):
                self.contract()

    def save_contract(self, contract):
        contract_path = self.work / "input contract.json"
        contract_path.write_text(json.dumps(contract), encoding="utf-8")
        return contract_path.name

    def test_check_plan_matches_all_lab_inputs_without_authority(self):
        contract = self.contract()
        result = self.invoke("check-plan", contract["revision"], self.save_contract(contract))
        self.assertEqual(result.returncode, 0, result.stderr)
        report = json.loads(result.stdout)
        self.assertEqual(report["matched_files"], 121)
        self.assertEqual(report["expected_files"], report["prepared_files"])
        self.assertFalse(report["package_generated"])
        self.assertEqual(report["authorization"], "NOT_EVALUATED")
        self.assertEqual(len(list(self.work.iterdir())), 1)

    def test_check_plan_reports_content_and_member_discrepancies(self):
        contract = self.contract()
        path = "components/MainScene.xml"
        contract["inputs"][path] = {
            "size": 1436,
            "sha256": "218558321ee7b836c9e9be92903e993cf755aa79772ed416709e1d08f6cbfcdb",
        }
        contract["inputs"]["absent.xml"] = contract["inputs"].pop("NOTICE.txt")
        result = self.invoke("check-plan", contract["revision"], self.save_contract(contract))
        self.assertEqual(result.returncode, 1, result.stderr)
        report = json.loads(result.stdout)
        self.assertEqual(report["matched_files"], 119)
        self.assertEqual(report["missing"], ["absent.xml"])
        self.assertEqual(report["unexpected"], ["NOTICE.txt"])
        self.assertEqual(report["changed"], {path: ["size", "sha256"]})
        self.assertEqual(len(list(self.work.iterdir())), 1)

    def test_check_plan_rejects_wrong_revision(self):
        contract = self.contract()
        pin = contract["revision"]
        contract["revision"] = "0" * 40
        result = self.invoke("check-plan", pin, self.save_contract(contract))
        self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
        self.assertIn("revision", result.stderr.lower())
        self.assertEqual(len(list(self.work.iterdir())), 1)

    def test_authority_denial_produces_no_stage(self):
        evidence = self.work / "test_evidence.json"
        evidence.write_text(json.dumps({"revision": self.revision}))
        result = self.invoke("check-authority", self.revision, evidence.name)
        self.assertEqual(result.returncode, 2, result.stderr)
        report = json.loads(result.stdout)
        self.assertFalse(report["admitted"])
        self.assertIn("direction_admission_absent", report["blockers"])
        self.assertEqual(list(self.work.iterdir()), [evidence])

    def test_authority_rejects_evidence_for_another_revision(self):
        evidence = self.work / "test_evidence.json"
        evidence.write_text(json.dumps({"revision": "0" * 40}))
        result = self.invoke("check-authority", self.revision, evidence.name)
        self.assertEqual(result.returncode, 2, result.stderr)
        self.assertIn("requested_revision_mismatch", json.loads(result.stdout)["blockers"])
        self.assertEqual(list(self.work.iterdir()), [evidence])

    def test_short_or_unknown_revisions_cannot_stage(self):
        for revision in (self.revision[:7], "0" * 40):
            with self.subTest(revision=revision):
                result = self.invoke("plan", revision)
                self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
                self.assertEqual(list(self.work.iterdir()), [])

    def test_package_denial_never_reads_artifact_authorization_or_stages(self):
        evidence = self.work / "test_evidence.json"
        evidence.write_text(json.dumps({"revision": self.revision}))
        result = self.invoke("package", self.revision, evidence.name, "does_not_exist.json",
                             "0" * 64, "XuperTV-Roku-2.0.56.zip")
        self.assertEqual(result.returncode, 2, result.stderr)
        blockers = json.loads(result.stdout)["blockers"]
        self.assertIn("direction_admission_absent", blockers)
        self.assertIn("package_authorization_not_adjudicated", blockers)
        self.assertEqual(list(self.work.iterdir()), [evidence])

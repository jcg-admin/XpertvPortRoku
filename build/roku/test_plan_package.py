"""Prueba preparación y denegación sin empaquetar ni desplegar."""

import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest

SCRIPT = Path(__file__).resolve().with_name("plan_package.sh")
ROOT = SCRIPT.parents[2]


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

    def invoke(self, *args):
        return subprocess.run(
            ["sh", str(SCRIPT), *args], cwd=self.work, env=self.env,
            capture_output=True, text=True, timeout=45,
        )

    def test_plan_stages_and_cleans_only_temporary_sources(self):
        first = self.invoke("plan", self.revision)
        second = self.invoke("plan", self.revision)
        self.assertEqual(first.returncode, 0, first.stderr)
        self.assertEqual(second.returncode, 0, second.stderr)
        self.assertEqual(first.stdout, second.stdout)
        receipt = json.loads(first.stdout)
        self.assertEqual(receipt["source_revision"], self.revision)
        self.assertIn("NOTICE.txt", receipt["files"])
        self.assertFalse(receipt["package_generated"])
        self.assertEqual(receipt["native"], "NOT_RUN")
        self.assertEqual(list(self.work.iterdir()), [])

    def test_open_and_recovery_share_transport_locator(self):
        player = (ROOT / "xupertv-roku/components/VideoPlayer.brs").read_text(encoding="utf-8")
        transport = (ROOT / "xupertv-roku/components/LiveManifestTransport.brs").read_text(
            encoding="utf-8")
        wiring = (ROOT / "xupertv-roku/components/VideoPlayer.xml").read_text(encoding="utf-8")
        self.assertIn('uri="pkg:/components/LiveManifestTransport.brs"', wiring)
        self.assertEqual(player.count("= LiveProxyPlaybackUrl()"), 2)
        self.assertIn("PlayUrl(LiveProxyPlaybackUrl(), m.streamHeaders)", transport)
        self.assertEqual(transport.count("function LiveProxyPlaybackUrl()"), 1)
        self.assertNotIn("/live.m3u8", player)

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

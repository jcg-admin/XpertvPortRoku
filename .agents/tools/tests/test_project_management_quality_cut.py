"""Pruebas para conservar líneas base y rechazar promociones no acreditadas."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

import project_management_quality_cut as quality
import project_management_autonomy as autonomy

ROOT = Path(__file__).resolve().parents[3]


class QualityCutTest(unittest.TestCase):
    def test_documentary_sources_are_bound_independently(self):
        report = quality.verify_catalogs(ROOT)
        self.assertEqual(report["catalogs"]["structure"]["rows"], {"historical": 8704, "current": 9129})
        self.assertEqual(report["catalogs"]["transports"]["rows"], {"historical": 428, "current": 438})
        self.assertEqual(set(quality.verify_isolation(ROOT)["profiles"]), {"optimized", "diagnostic"})
        self.assertEqual(quality.verify_render_plan(ROOT, report)["sphinx"]["html"], 191)

    def test_explicit_catalog_cannot_replace_historical_default(self):
        for name in ("structure", "transports"):
            with self.subTest(name=name), tempfile.TemporaryDirectory() as temp:
                script = ROOT / f".agents/tools/{name}.py"
                historic = subprocess.run([sys.executable, "-B", str(script), "--check"],
                                          capture_output=True, check=False)
                self.assertNotEqual(historic.returncode, 0)
                path = Path(temp) / f"{name}-current.tsv"
                path.write_bytes(subprocess.check_output([sys.executable, "-B", str(script)]))
                current = subprocess.run([sys.executable, "-B", str(script), "--check",
                                          "--snapshot", str(path)], capture_output=True, check=False)
                self.assertEqual(current.returncode, 0, current.stderr)
                wrong = Path(temp) / name
                wrong.write_bytes(path.read_bytes().replace(b"archivo", b"invalid", 1))
                changed = subprocess.run([sys.executable, "-B", str(script), "--check",
                                          "--snapshot", str(wrong)], capture_output=True, check=False)
                self.assertNotEqual(changed.returncode, 0)

    def test_initial_route_does_not_convert_attempt_to_decode(self):
        proof = autonomy.initial_routing(ROOT)
        self.assertEqual(proof["fixtures"]["unsupported_no_bridge"], ["HEVC", 1, 0])
        self.assertEqual(proof["fixtures"]["unsupported_bridge"], ["HEVC", 0, 1])
        self.assertFalse(proof["native_playback"])
        self.assertEqual(proof["assertions_pass"], 12)

    def test_isolation_receipt_does_not_call_native_or_lift_deployment(self):
        evidence = quality.verify_isolation(ROOT)
        for key in ("native_executables_run", "bld07_changed", "ota_performed", "remote_push"):
            self.assertIs(evidence[key], False)
        proof = json.loads((ROOT / quality.INTAKE / "c04-sufficiency.json").read_bytes())
        self.assertFalse(proof["runtime_equivalence"])
        self.assertTrue(all(r["blocks"] for r in proof["views"]))

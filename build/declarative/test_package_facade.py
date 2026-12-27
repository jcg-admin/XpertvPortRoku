"""Verifica la fachada de empaquetado con insumos sintéticos."""
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile
import zipfile
import unittest
from unittest.mock import patch
import package_channel as target


class PackageTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.stage = self.root/'stage'; self.stage.mkdir()
        for name in ('manifest','components/a.xml','images/a.png','rsc/a.dat','source/a.brs'):
            path = self.stage/name; path.parent.mkdir(exist_ok=True); path.write_bytes(name.encode())
        self.output = self.root/'Channel.zip'
        self.auth = self.root/'authorization.json'
        expected = self.root/'fixture.zip'
        target.packages.build(self.stage, expected)
        self.revision = subprocess.check_output(['git','-C',str(target.ROOT),'rev-parse','HEAD'],text=True).strip()
        self.profile = 'experimental-fixture'
        self.auth.write_text(json.dumps({'revision':self.revision,'profile':self.profile,
            'inputs':target.inventory(self.stage),'output':target.identity(expected.read_bytes())}))
        self.digest = hashlib.sha256(self.auth.read_bytes()).hexdigest()

    def run_pack(self, digest=None, revision=None, profile=None):
        return target.pack(self.stage,self.output,self.auth,digest or self.digest,revision or self.revision,profile or self.profile)

    def test_historical_profile_is_not_dispatched(self):
        import sys
        result = subprocess.run(
            [sys.executable, str(Path(target.__file__)), "--historical", "XuperTV-v3-fixed.zip",
             "--destination", str(self.output)], text=True, capture_output=True,
        )
        self.assertEqual(result.returncode, 2)
        self.assertIn("unrecognized arguments", result.stderr)
        self.assertFalse(self.output.exists())

    def test_experimental_success(self):
        self.assertEqual(self.run_pack(),json.loads(self.auth.read_text())['output'])
        self.assertTrue(self.output.is_file())

    def test_wrong_digest(self):
        with self.assertRaisesRegex(ValueError,'autorización'): self.run_pack('0'*64)
        self.assertFalse(self.output.exists())

    def test_wrong_revision_or_profile(self):
        for kwargs in ({'revision':'b'*40},{'profile':'other'}):
            with self.assertRaisesRegex(ValueError,'perfil'): self.run_pack(**kwargs)
        self.assertFalse(self.output.exists())

    def test_wrong_input(self):
        (self.stage/'manifest').write_bytes(b'changed')
        with self.assertRaisesRegex(ValueError,'entrada'): self.run_pack()
        self.assertFalse(self.output.exists())

    def test_wrong_result_size(self):
        auth=json.loads(self.auth.read_text()); auth['output']['bytes']+=1
        self.auth.write_text(json.dumps(auth))
        with self.assertRaisesRegex(ValueError,'salida'): self.run_pack(hashlib.sha256(self.auth.read_bytes()).hexdigest())
        self.assertFalse(self.output.exists())

    def test_occupied(self):
        self.output.write_bytes(b'occupied')
        with self.assertRaises(ValueError): self.run_pack()
        self.assertEqual(self.output.read_bytes(),b'occupied')

    def test_failed_write(self):
        def fail(stage, output):
            output.write_bytes(b'partial'); raise OSError('write')
        with patch.object(target.packages,'build',side_effect=fail):
            with self.assertRaises(OSError): self.run_pack()
        self.assertFalse(self.output.exists())

    def test_symlink_input(self):
        file=self.stage/'rsc/a.dat'; data=file.read_bytes(); file.unlink()
        outside=self.root/'external'; outside.write_bytes(data); file.symlink_to(outside)
        with self.assertRaises(ValueError): self.run_pack()
        self.assertFalse(self.output.exists())

    def test_owned_roku_is_deterministic_and_requires_the_gate(self):
        (self.stage / "manifest").write_bytes(b"major_version=2\nminor_version=0\nbuild_version=56\n")
        (self.stage / "NOTICE.txt").write_bytes(b"synthetic notice")
        first = self.root / "first.zip"
        second = self.root / "second.zip"
        target.packages.build_canonical(self.stage, first)
        target.packages.build_canonical(self.stage, second)
        self.assertEqual(first.read_bytes(), second.read_bytes())
        with zipfile.ZipFile(first) as archive:
            self.assertEqual(archive.namelist(), sorted(archive.namelist()))
            for item in archive.infolist():
                self.assertEqual(item.compress_type, zipfile.ZIP_STORED)
                self.assertEqual(item.date_time, (1980, 1, 1, 0, 0, 0))
                self.assertEqual(item.create_system, 3)
                self.assertEqual(item.external_attr >> 16, 0o100644)
        output = self.root / "XuperTV-Roku-2.0.56.zip"
        self.auth.write_text(json.dumps({"revision": self.revision, "profile": "owned-roku",
            "version": "2.0.56", "inputs": target.inventory(self.stage),
            "output": target.identity(first.read_bytes())}))
        digest = hashlib.sha256(self.auth.read_bytes()).hexdigest()
        with self.assertRaisesRegex(ValueError, "Quality Gate evidence"):
            target.pack(self.stage, output, self.auth, digest, self.revision, "owned-roku")
        self.assertFalse(output.exists())
        evidence = self.root / "synthetic-evidence.json"
        evidence.write_bytes(b"{}")
        with patch.object(target, "require_roku_gate") as gate:
            wrong = self.root / "XuperTV-Roku-2.0.55.zip"
            with self.assertRaisesRegex(ValueError, "version or output name"):
                target.pack(self.stage, wrong, self.auth, digest, self.revision,
                            "owned-roku", gate_evidence=evidence)
            self.assertFalse(wrong.exists())
            target.pack(self.stage, output, self.auth, digest, self.revision,
                        "owned-roku", gate_evidence=evidence)
            gate.assert_called_with(evidence, self.revision, digest)
        self.assertEqual(output.read_bytes(), first.read_bytes())


    def first_construction(self):
        (self.stage / "manifest").write_bytes(b"major_version=2\nminor_version=0\nbuild_version=56\n")
        (self.stage / "NOTICE.txt").write_bytes(b"synthetic notice")
        return {"revision": self.revision, "profile": "owned-roku", "version": "2.0.56",
                "mode": "first_construction", "inputs": target.inventory(self.stage)}

    def pack_owned_fixture(self, contract, output):
        self.auth.write_text(json.dumps(contract))
        digest = hashlib.sha256(self.auth.read_bytes()).hexdigest()
        with patch.object(target, "require_roku_gate") as gate:
            result = target.pack(self.stage, output, self.auth, digest, self.revision,
                                 "owned-roku", gate_evidence=self.auth)
            gate.assert_called_once_with(self.auth, self.revision, digest)
        return result

    def test_first_construction_records_observed_bytes_without_output_pin(self):
        contract = self.first_construction()
        output = self.root / "XuperTV-Roku-2.0.56.zip"
        receipt = self.pack_owned_fixture(contract, output)
        identity = target.identity(output.read_bytes())
        self.assertEqual(receipt["sha256"], identity["sha256"])
        self.assertEqual(receipt["bytes"], identity["bytes"])
        self.assertEqual(receipt["mode"], "first_construction")
        self.assertEqual(receipt["qualification"], "NOT_VERIFIED")
        self.assertEqual(receipt["distribution"], "NOT_RUN")
        with zipfile.ZipFile(output) as archive:
            self.assertIsNone(archive.testzip())
            self.assertEqual(set(archive.namelist()), set(contract["inputs"]))

    def test_first_construction_rejects_an_output_pin_or_unrecognized_fields(self):
        contract = self.first_construction()
        output = self.root / "XuperTV-Roku-2.0.56.zip"
        for invalid in ({"output": {"bytes": 1, "sha256": "a" * 64}},
                        {"extra": "not adjudicated"}, {"mode": "unknown"}):
            with self.subTest(invalid=invalid):
                with self.assertRaisesRegex(ValueError, "authorization fields or mode"):
                    self.pack_owned_fixture({**contract, **invalid}, output)
                self.assertFalse(output.exists())

    def test_rebuild_still_requires_an_exact_output_pin(self):
        contract = self.first_construction()
        contract["mode"] = "rebuild"
        output = self.root / "XuperTV-Roku-2.0.56.zip"
        with self.assertRaisesRegex(ValueError, "authorization fields or mode"):
            self.pack_owned_fixture(contract, output)
        self.assertFalse(output.exists())


if __name__=='__main__': unittest.main()

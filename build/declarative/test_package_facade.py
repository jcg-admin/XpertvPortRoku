"""Contratos de fachada sin repetir las construcciones históricas."""
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile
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

    def test_delegate_exact_once(self):
        with patch.object(target.subprocess,'run') as run:
            target.historical('XuperTV-v3-fixed.zip',self.output)
        run.assert_called_once_with(['bash',str(target.ROOT/'build/historical-zip.sh'),'ART-003',str(self.output)],check=True)

    def test_delegate_propagates_failure(self):
        with patch.object(target.subprocess,'run',side_effect=subprocess.CalledProcessError(2,'target')):
            with self.assertRaises(subprocess.CalledProcessError):
                target.historical('XuperTV-vManguangua-fixed.zip',self.output)

    def test_unknown_historical(self):
        with self.assertRaises(ValueError): target.historical('Channel.zip',self.output)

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

if __name__=='__main__': unittest.main()

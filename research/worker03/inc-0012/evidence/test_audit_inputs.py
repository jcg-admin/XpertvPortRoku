"""Contratos de identidad y rechazo sin ejecutar distribuciones."""
import io
import tempfile
import tarfile
import unittest
import zipfile
from pathlib import Path
from audit_inputs import compare_node, inspect_net48, file_sha


class AuditTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.base = Path(self.temp.name)
        self.root = self.base / 'root'
        self.root.mkdir()
        self.tar = self.base / 'fixture.tar'

    def tearDown(self):
        self.temp.cleanup()

    def fixture(self, name='node/bin/node'):
        with tarfile.open(self.tar,'w') as archive:
            info = tarfile.TarInfo(name)
            info.size = 4
            archive.addfile(info,io.BytesIO(b'node'))
        (self.root/'bin').mkdir()
        (self.root/'bin/node').write_bytes(b'node')

    def test_identity(self):
        self.fixture()
        self.assertTrue(compare_node(self.tar,self.root,file_sha(self.tar),'node')['matched'])

    def test_digest_rejection(self):
        self.fixture()
        with self.assertRaisesRegex(ValueError,'identidad esperada'):
            compare_node(self.tar,self.root,'0'*64,'node')

    def test_changed_file(self):
        self.fixture()
        (self.root/'bin/node').write_bytes(b'xxxx')
        self.assertFalse(compare_node(self.tar,self.root,file_sha(self.tar),'node')['matched'])

    def test_indirect_parent(self):
        self.fixture()
        (self.root/'bin/node').unlink()
        (self.root/'bin').rmdir()
        (self.root/'bin').symlink_to(self.base)
        with self.assertRaisesRegex(ValueError,'Ancestro indirecto'):
            compare_node(self.tar,self.root,file_sha(self.tar),'node')

    def test_traversal(self):
        self.fixture('node/../outside')
        with self.assertRaisesRegex(ValueError,'Ruta no admitida'):
            compare_node(self.tar,self.root,file_sha(self.tar),'node')

    def test_npm_extra(self):
        self.fixture()
        path = self.root/'lib/node_modules/npm/extra.js'
        path.parent.mkdir(parents=True)
        path.write_text('fixture')
        self.assertFalse(compare_node(self.tar,self.root,file_sha(self.tar),'node')['matched'])

    def test_net48_wrong_identity(self):
        archive = self.base/'fixture.zip'
        with zipfile.ZipFile(archive,'w') as z:
            z.writestr('a.nuspec','<package><metadata><id>other</id><version>1.0.3</version></metadata></package>')
        with self.assertRaisesRegex(ValueError,'NuGet incorrecta'):
            inspect_net48(archive,file_sha(archive),{})

    def test_net48_reference_missing(self):
        archive = self.base/'fixture.zip'
        with zipfile.ZipFile(archive,'w') as z:
            z.writestr('a.nuspec','<package><metadata><id>Microsoft.NETFramework.ReferenceAssemblies.net48</id><version>1.0.3</version></metadata></package>')
        with self.assertRaises(KeyError):
            inspect_net48(archive,file_sha(archive),{'shared':['mscorlib'],'Bridge':[],'Installer':[]})


if __name__ == '__main__':
    unittest.main()

"""Contratos de recepción del ZIP, no del runtime Roku."""
import tempfile
import unittest
import warnings
import zipfile
from pathlib import Path

from package_characterize import validate_zip


class PackageGateTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.path = Path(self.tmp.name) / 'candidate.zip'
        self.expected = {'manifest': b'build_version=50\n',
                         'source/main.brs': b'sub Main(): end sub\n'}

    def write(self, entries):
        with warnings.catch_warnings():
            warnings.simplefilter('ignore', UserWarning)
            with zipfile.ZipFile(self.path, 'w') as archive:
                for name, data in entries:
                    archive.writestr(name, data)

    def test_exact(self):
        self.write(self.expected.items())
        validate_zip(self.path, self.expected)

    def test_missing(self):
        self.write([('manifest', self.expected['manifest'])])
        with self.assertRaises(ValueError):
            validate_zip(self.path, self.expected)

    def test_extra(self):
        self.write([*self.expected.items(), ('installer/a.cs', b'x')])
        with self.assertRaises(ValueError):
            validate_zip(self.path, self.expected)

    def test_changed_valid_crc(self):
        self.write([('manifest', b'build_version=49\n'),
                    ('source/main.brs', self.expected['source/main.brs'])])
        with self.assertRaises(ValueError):
            validate_zip(self.path, self.expected)

    def test_duplicate(self):
        self.write([*self.expected.items(), ('manifest', b'x')])
        with self.assertRaises(ValueError):
            validate_zip(self.path, self.expected)

    def test_unsafe(self):
        for name in ('../escape', '/absolute', 'source\\escape',
                     'source/../escape', 'C:/escape'):
            with self.subTest(name=name):
                self.write([*self.expected.items(), (name, b'x')])
                with self.assertRaises(ValueError):
                    validate_zip(self.path, {**self.expected, name: b'x'})

    def test_bad_crc(self):
        self.write(self.expected.items())
        data = self.path.read_bytes().replace(b'build_version=50',
                                              b'build_version=51', 1)
        self.path.write_bytes(data)
        with self.assertRaises(ValueError):
            validate_zip(self.path, self.expected)


if __name__ == '__main__':
    unittest.main(verbosity=2)

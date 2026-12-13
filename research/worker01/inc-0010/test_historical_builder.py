"""Contratos nuevos para perfil, expansión y colisiones ZIP."""
import copy
import json
import tempfile
import unittest
import zipfile
from pathlib import Path

from historical_builder import validate_candidate, validate_profile

PROFILE = json.loads((Path(__file__).parent / 'profiles/ART-003.json').read_text())


class ProfileTests(unittest.TestCase):
    def reject(self, change):
        profile = copy.deepcopy(PROFILE)
        change(profile)
        with self.assertRaises(ValueError):
            validate_profile(profile)

    def test_valid_profile(self):
        validate_profile(copy.deepcopy(PROFILE))

    def test_unsupported_flags_and_extras(self):
        self.reject(lambda p: p['entries'][0].update(flag_bits=8))
        self.reject(lambda p: p['entries'][0].update(local_extra='01000000'))

    def test_source_path_not_member(self):
        self.reject(lambda p: p['entries'][0].update(path='XuperTV-v3-fixed.zip'))

    def test_wrong_revision(self):
        self.reject(lambda p: p['entries'][0].update(revision='HEAD'))

    def test_duplicate_and_case_collision(self):
        self.reject(lambda p: p['entries'].__setitem__(1, p['entries'][0]))
        def collision(p):
            p['entries'][1]['name'] = 'MANIFEST'
            p['entries'][1]['path'] = p['source_root'] + '/MANIFEST'
        self.reject(collision)

    def test_expansion_limits(self):
        self.reject(lambda p: p['entries'][0].update(bytes=2**30))

    def test_missing_manifest(self):
        def mutate(p):
            p['entries'][0].update(name='source/other.brs',
                                   path=p['source_root'] + '/source/other.brs')
        self.reject(mutate)


class CandidateTests(unittest.TestCase):
    def make(self, members):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        path = Path(directory.name) / 'fixture.zip'
        with zipfile.ZipFile(path, 'w', compression=zipfile.ZIP_DEFLATED) as z:
            for name, data in members.items():
                z.writestr(name, data)
        return path

    def test_valid_candidate(self):
        entries = {'manifest': b'major_version=2\nminor_version=0\nbuild_version=47\n',
                   'source/main.brs': b'sub Main(): end sub\n'}
        validate_candidate(self.make(entries), entries)

    def test_case_collision(self):
        entries = {'manifest': b'x', 'source/a.brs': b'x', 'source/A.brs': b'y'}
        with self.assertRaises(ValueError):
            validate_candidate(self.make(entries), entries)

    def test_prefix_collision(self):
        entries = {'manifest': b'x', 'source/a': b'x', 'source/a/b': b'y'}
        with self.assertRaises(ValueError):
            validate_candidate(self.make(entries), entries)

    def test_high_ratio(self):
        entries = {'manifest': b'x', 'source/a.brs': b'A' * 1000000}
        with self.assertRaises(ValueError):
            validate_candidate(self.make(entries), entries)

    def test_missing_manifest(self):
        entries = {'source/main.brs': b'x'}
        with self.assertRaises(ValueError):
            validate_candidate(self.make(entries), entries)


if __name__ == '__main__':
    unittest.main(verbosity=2)

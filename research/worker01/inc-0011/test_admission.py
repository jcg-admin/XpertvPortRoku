"""Contratos discriminantes de admisión y publicación histórica."""
import hashlib
import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import historical_admission as gate

HERE = Path(__file__).resolve().parent
PROFILES = HERE.parent / 'inc-0010' / 'profiles'


class AdmissionTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.output = self.root / 'accepted.zip'
        self.profile = PROFILES / 'ART-003.json'
        self.policy = json.loads((HERE / 'admission-policy.json').read_bytes())
        self.record = self.policy['approved_profiles']['ART-003']

    def test_policy_substitution(self):
        p = self.root / 'policy.json'
        d = json.loads((HERE / 'admission-policy.json').read_bytes())
        d['approved_profiles']['ART-003']['expected_sha256'] = '0' * 64
        p.write_text(json.dumps(d))
        with self.assertRaises(ValueError):
            gate.read_policy(p)

    def test_timestamp_change_rejected_before_construction(self):
        p = self.root / 'altered.json'
        d = json.loads(self.profile.read_bytes())
        d['entries'][0]['date_time'][-1] += 2
        p.write_text(json.dumps(d))
        with patch.object(gate, 'construct') as construct:
            with self.assertRaises(ValueError):
                gate.admit(self.root, 'ART-003', p, self.output)
            construct.assert_not_called()
        self.assertFalse(self.output.exists())

    def test_other_authorized_profile_not_interchangeable(self):
        with patch.object(gate, 'construct') as construct:
            with self.assertRaises(ValueError):
                gate.admit(self.root, 'ART-003', PROFILES / 'ART-004.json',
                           self.output)
            construct.assert_not_called()
        self.assertFalse(self.output.exists())

    def test_revision_pinned_independently(self):
        record = dict(self.record, source_revision='0' * 40)
        with self.assertRaises(ValueError):
            gate.check_profile(self.profile.read_bytes(), 'ART-003', record)

    def test_wrong_revision_resolution(self):
        with patch.object(gate, 'resolve_revision', return_value='0' * 40), \
                patch.object(gate, 'construct') as construct:
            with self.assertRaises(ValueError):
                gate.admit(self.root, 'ART-003', self.profile, self.output)
            construct.assert_not_called()
        self.assertFalse(self.output.exists())

    def test_valid_hash_and_length(self):
        p = self.root / 'candidate.zip'
        data = b'authorized sample'
        p.write_bytes(data)
        gate.check_result(p, {'expected_size': len(data),
                              'expected_sha256': hashlib.sha256(data).hexdigest()})

    def test_same_length_wrong_digest(self):
        p = self.root / 'candidate.zip'
        p.write_bytes(b'abc')
        with self.assertRaises(ValueError):
            gate.check_result(p, {'expected_size': 3,
                                  'expected_sha256': hashlib.sha256(b'xyz').hexdigest()})

    def test_wrong_length(self):
        p = self.root / 'candidate.zip'
        p.write_bytes(b'abc')
        with self.assertRaises(ValueError):
            gate.check_result(p, {'expected_size': 4,
                                  'expected_sha256': hashlib.sha256(b'abc').hexdigest()})

    def test_builder_success_cannot_publish_wrong_result(self):
        def wrong(repo, profile, staged):
            staged.write_bytes(b'wrong')
            return {'sha256': self.record['expected_sha256'],
                    'size': self.record['expected_size']}
        with patch.object(gate, 'resolve_revision',
                          return_value=self.record['source_revision']), \
                patch.object(gate, 'construct', side_effect=wrong):
            with self.assertRaises(ValueError):
                gate.admit(self.root, 'ART-003', self.profile, self.output)
        self.assertFalse(self.output.exists())
        self.assertEqual(list(self.root.iterdir()), [])

    def test_existing_destination_preserved(self):
        self.output.write_bytes(b'prior')
        with patch.object(gate, 'construct') as construct:
            with self.assertRaises(ValueError):
                gate.admit(self.root, 'ART-003', self.profile, self.output)
            construct.assert_not_called()
        self.assertEqual(self.output.read_bytes(), b'prior')

    def test_publication_race_no_overwrite(self):
        staged = self.root / 'stage.zip'
        staged.write_bytes(b'new')
        self.output.write_bytes(b'prior')
        with self.assertRaises(FileExistsError):
            gate.publish(staged, self.output)
        self.assertEqual(self.output.read_bytes(), b'prior')

    def test_symlink_result_rejected(self):
        p = self.root / 'candidate.zip'
        original = self.root / 'external.zip'
        original.write_bytes(b'abc')
        p.symlink_to(original)
        with self.assertRaises(ValueError):
            gate.check_result(p, {'expected_size': 3,
                                  'expected_sha256': hashlib.sha256(b'abc').hexdigest()})

    def test_missing_staged_result(self):
        with self.assertRaises(ValueError):
            gate.check_result(self.root / 'missing.zip', self.record)


if __name__ == '__main__':
    unittest.main()

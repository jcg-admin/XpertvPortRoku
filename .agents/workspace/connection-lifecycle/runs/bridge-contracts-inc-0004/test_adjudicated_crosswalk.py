"""Comprueba autoridad, trazabilidad y fronteras, no ejecución C#."""
import hashlib
import json
from pathlib import Path
import sys
import unittest

HERE = Path(__file__).resolve().parent
CONTRACT = Path(sys.argv.pop(1)).resolve()


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


class Crosswalk(unittest.TestCase):
    def setUp(self):
        self.contract = json.loads(CONTRACT.read_text())
        self.addendum = json.loads(
            (HERE / 'scenario-crosswalk-addendum.json').read_text())
        self.rows = self.addendum['rows']

    def test_binding_identity(self):
        self.assertEqual(digest(CONTRACT),
            '1d1561406316cb88ffef5f0923e8222a856a39f82b9578ffb752e65ae0d8f20c')
        self.assertEqual(self.addendum['authority_sha256'], digest(CONTRACT))
        self.assertEqual(self.contract['version'], '1.1.0')

    def test_exact_twenty_oracles(self):
        self.assertEqual(len(self.rows), 20)
        self.assertEqual([r['scenario'] for r in self.rows],
                         [f'S{i:02}' for i in range(1, 21)])
        for row, expected in zip(self.rows, self.contract['scenarios']):
            self.assertEqual(row['case'], expected['case'])
            self.assertEqual(row['oracle'], expected['oracle'])
            self.assertEqual(row['finding'], expected.get('finding'))

    def test_preserve_historical_mapping(self):
        path = HERE.parent / 'inc-0003/scenario-crosswalk.json'
        self.assertEqual(self.addendum['historical_crosswalk_sha256'],
                         digest(path))
        prior = json.loads(path.read_text())['rows']
        self.assertEqual([r['historical_mapping'] for r in self.rows[:16]],
                         prior)
        self.assertTrue(all(r['historical_mapping'] is None
                            for r in self.rows[16:]))

    def test_no_false_runtime_qualification(self):
        for row in self.rows:
            self.assertFalse(row['qualification'])
            self.assertEqual(row['runtime_status'], 'not_run_X02')
        self.assertEqual(self.addendum['runtime_executed'], 0)
        self.assertEqual(self.rows[16]['runtime_plan']['expected_http'], 409)
        self.assertEqual(self.rows[17]['runtime_plan']['expected_http'],
                         [503, 409])
        self.assertIsNone(self.rows[18]['runtime_plan']['expected_http']
                          ['disconnect'])
        self.assertEqual(self.rows[19]['runtime_plan']['expected_http'], 403)


if __name__ == '__main__':
    unittest.main(verbosity=2)

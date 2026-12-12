"""Pruebas del mecanismo de clasificación, no del producto ni del protocolo."""
import json
import unittest
from prepare_x01_callback import CASES, classify


def observations(**overrides):
    return '\n'.join('@' + json.dumps([key, *overrides.get(key, value)])
                     for key, value in CASES.items())


class ClassifierTests(unittest.TestCase):
    def test_matching_observations(self):
        self.assertEqual(classify(observations(), 0)['state'],
                         'callback_observations_match')

    def test_expected_invalid_response_is_red(self):
        self.assertEqual(classify(observations(**{'wrong-request':
                         [1, 0, 'sid-other', True]}), 0)['state'],
                         'discriminating_red')

    def test_incomplete_output_not_red(self):
        self.assertEqual(classify('\n'.join(observations().splitlines()[:-1]),
                                  0)['state'], 'invalid_observations_not_red')

    def test_failed_positive_control_not_red(self):
        self.assertEqual(classify(observations(valid=[0, 0, '', False]),
                                  0)['state'], 'control_failure_not_red')

    def test_runtime_error_not_red(self):
        self.assertEqual(classify(observations(), 1)['state'],
                         'harness_error_not_red')

    def test_unexpected_output_not_red(self):
        self.assertEqual(classify(observations(**{'wrong-request':
                         [0, 2, '', False]}), 0)['state'], 'unexpected_not_red')

    def test_duplicate_observation_not_red(self):
        self.assertEqual(classify(observations() + '\n' +
                         observations().splitlines()[0], 0)['state'],
                         'invalid_observations_not_red')


if __name__ == '__main__':
    unittest.main(verbosity=2)

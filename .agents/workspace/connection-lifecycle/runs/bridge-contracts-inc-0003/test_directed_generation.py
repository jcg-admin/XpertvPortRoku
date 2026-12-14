"""Controles de generación y fixture; no prueban el runtime C#."""
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
from collections import Counter
from prepare_directed import generate, SOURCE, HERE


class Generation(unittest.TestCase):
    def test_source_provenance_and_reproducibility(self):
        with tempfile.TemporaryDirectory() as a, tempfile.TemporaryDirectory() as b:
            first = generate(Path(a)); second = generate(Path(b))
            self.assertEqual(first, second)
            for name in ('BridgeDirected','InstallerDirected'):
                self.assertEqual((Path(a)/(name+'.cs')).read_bytes(),
                                 (Path(b)/(name+'.cs')).read_bytes())
                self.assertFalse(first[name]['executed'])

    def test_oracle_does_not_conflate_loss_with_cancel(self):
        with tempfile.TemporaryDirectory() as a:
            generate(Path(a)); code=(Path(a)/'BridgeDirected.cs').read_text()
            self.assertIn('OBS BR-LOSS',code)
            self.assertNotIn('RED_X01:', code)
            self.assertIn('OBS BR-OLD-ACCEPT',code)
            self.assertIn('Begin(listener, "/stop", "", "not-current")',code)
            self.assertIn('unsupported == 404',code)
            self.assertIn('BeforeAdmission(title); long owner = KillActiveStream();',code)
            self.assertIn('BeforeResponse(title); SendJson(ns, 200, okJson);',code)

    def test_installer_method_extracted_verbatim(self):
        with tempfile.TemporaryDirectory() as a:
            generate(Path(a)); code=(Path(a)/'InstallerDirected.cs').read_text()
            original=(SOURCE/'XuperTvInstaller.cs').read_text()
            begin=original.index('        private string PostPluginInstall(')
            end=original.index('\n        }',begin)+len('\n        }')
            self.assertIn(original[begin:end],code)

    def test_priority_and_scenario_counts(self):
        methods=json.loads((HERE/'method-qualification-addendum.json').read_text())
        self.assertEqual(Counter(x['coordination_priority_unit'] for x in methods['priority']),
                         {'D01':8,'D02':8,'D03':11})
        self.assertEqual(len({(x['component'],x['token']) for x in methods['priority']}),27)
        self.assertTrue(all(not x['promotion'] for x in methods['priority']))
        scenarios=json.loads((HERE/'scenario-crosswalk.json').read_text())['rows']
        self.assertEqual([r['scenario'] for r in scenarios],[f'S{i:02}' for i in range(1,17)])
        self.assertEqual(len({v for r in scenarios for v in r['historical_model_cases']}),12)
        self.assertTrue(all(r['execution']=='not_run' for r in scenarios))


if __name__ == '__main__': unittest.main(verbosity=2)

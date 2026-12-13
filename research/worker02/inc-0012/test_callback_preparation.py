"""Comprueba preimágenes, cuerpos históricos seleccionados y staging."""
import hashlib
import json
import tempfile
import unittest
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / 'inc-0011'))
import output_contract  # carga el lector existente sin modificarlo
from resource_contract import BASE, blob, ManagedImage
from prepare_callbacks import prepare

PARENT = 'fe17dd17306b1b713a41c9bc22fbe98eef02f1a4'
ROOT = HERE.parents[2]


class CallbackPreparation(unittest.TestCase):
    def test_three_exact_identities_and_accept_loop(self):
        rows = json.loads((ROOT / 'research/runs/worker02/inc-0001/method_contracts.json').read_text())['rows']
        gaps = json.loads((HERE.parent/'inc-0011/method-gap-addendum.json').read_text())
        # Las identidades se seleccionan por componente y token, no por nombre.
        keys = [('Bridge','0600002b'), ('Bridge','0600002c'),
                ('Installer','06000033'), ('Bridge','06000009')]
        for component, token in keys:
            row, = [r for r in rows if (r['component'],r['token']) == (component,token)]
            data = blob(BASE, 'XuperTV-Puente-PC.exe' if component=='Bridge' else 'XuperTV-Instalador.exe')
            self.assertEqual(hashlib.sha256(data).hexdigest(), row['artifact_sha256'])
            observation = ManagedImage(data).method(token)
            self.assertEqual(observation['body_sha256'], row['cil_sha256'])
            self.assertEqual(observation, row['binary_observation'])
            self.assertEqual(row['level_effective'], 5)
            self.assertTrue(any(r['component']==component and r['token']==token and
                r['cil_sha256']==row['cil_sha256'] and r['signature']==row['signature']
                for values in gaps.values() if isinstance(values,list) for r in values if isinstance(r,dict) and 'token' in r))

    def test_generation_and_exact_substitutions(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            a = prepare(PARENT, root/'a')
            b = prepare(PARENT, root/'b')
            self.assertEqual(a,b)
            expected = json.loads((HERE/'callback-generation.json').read_text())
            self.assertEqual(a,expected)
            for path in (root/'a').iterdir():
                self.assertEqual(path.read_bytes(),(root/'b'/path.name).read_bytes())
            for name, record in a['products'].items():
                raw = blob(PARENT, record['path'])
                for before,after in record['substitutions']:
                    self.assertEqual(raw.count(before.encode()),1)
                    raw = raw.replace(before.encode(), after.encode())
                self.assertEqual(raw,(root/'a'/name).read_bytes())
            source = (root/'a'/'XuperTvInstaller.cs').read_bytes()
            main = blob(PARENT, a['products']['XuperTvInstaller.cs']['path']).split(b'[STAThread]')[-1]
            self.assertTrue(source.endswith(main))


if __name__ == '__main__':
    unittest.main(verbosity=2)

"""Comprobación de entrada offline de los scripts existentes."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[3]


class EntryTests(unittest.TestCase):
    def test_node_empty_payload(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            proc = subprocess.run(['bash', ROOT/'build/node-tools.sh',
                 root/'new', '--offline', 'brs', root, root/'approval', '0'*64],
                 capture_output=True, text=True, timeout=10)
            self.assertNotEqual(proc.returncode, 0)
            self.assertIn('Falta npm/', proc.stderr)
            self.assertFalse((root/'new').exists())

    def test_dotnet_empty_payload(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            proc = subprocess.run(['bash', ROOT/'build/provision.sh',
                 '--offline', 'dotnet_and_net48', root, root/'new',
                 root/'approval', '0'*64], capture_output=True, text=True,
                 timeout=10)
            self.assertNotEqual(proc.returncode, 0)
            self.assertIn('Falta binary/', proc.stderr)
            self.assertFalse((root/'new').exists())

    def test_invalid_mode(self):
        proc = subprocess.run(['bash', ROOT/'build/provision.sh', '--bogus'],
                              capture_output=True, text=True, timeout=10)
        self.assertNotEqual(proc.returncode, 0)
        self.assertIn('Uso:', proc.stderr)


if __name__ == '__main__':
    unittest.main(verbosity=2)

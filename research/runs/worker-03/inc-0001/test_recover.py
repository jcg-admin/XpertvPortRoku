"""Comprueba la preparación independiente sin requerir un remoto."""
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
REV = '9b99313eb59e4a379f64b201be2e922e60f0bf67'


class RecoveryTest(unittest.TestCase):
    def test_profiles(self):
        with tempfile.TemporaryDirectory() as tmp:
            import os
            env = dict(os.environ, TMPDIR=tmp)
            roots = []
            for profile in ('optimized', 'diagnostic'):
                out = subprocess.check_output(
                    ['bash', 'build/recover.sh', REV, profile, 'prepare'],
                    cwd=ROOT, env=env, text=True)
                path = Path(out.splitlines()[0].split('recuperación ', 1)[1]) / 'source'
                self.assertEqual(subprocess.check_output(['git', '-C', str(path), 'rev-parse', 'HEAD'], text=True).strip(), REV)
                self.assertEqual(subprocess.check_output(['git', '-C', str(path), 'remote'], text=True), '')
                self.assertEqual(subprocess.check_output(['git', '-C', str(path), 'status', '--porcelain'], text=True), '')
                roots.append(path)
            self.assertNotEqual(*roots)

    def test_invalid_inputs(self):
        for rev, profile, mode in [('x', 'optimized', 'prepare'), (REV, 'other', 'prepare'), (REV, 'optimized', 'other')]:
            result = subprocess.run(['bash', 'build/recover.sh', rev, profile, mode], cwd=ROOT, capture_output=True)
            self.assertEqual(result.returncode, 2)


if __name__ == '__main__':
    unittest.main()

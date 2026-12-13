"""Controles del descubrimiento, no de un SDK real."""

import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from native_profile import inspect


class NativeProfileTests(unittest.TestCase):
    def test_private_path_and_pins(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            repo = root / 'repo'
            locks = repo / 'build/toolchain'
            locks.mkdir(parents=True)
            (repo / 'global.json').write_text(json.dumps({'sdk': {
                'version': '8.0.428', 'rollForward': 'disable',
                'allowPrerelease': False}}))
            sdk = root / 'private'
            compiler = 'sdk/8.0.428/Roslyn/bincore/csc.dll'
            (sdk / compiler).parent.mkdir(parents=True)
            (sdk / compiler).write_bytes(b'synthetic compiler')
            (sdk / 'dotnet').write_bytes(b'never executed')
            (sdk / 'dotnet').chmod(0o700)
            sha = hashlib.sha256(b'synthetic compiler').hexdigest()
            (locks / 'compiler.sha256').write_text(f'{sha}  {compiler}\n')
            expected = hashlib.sha256(b'valid fixture').hexdigest()
            (locks / 'downloads.sha256').write_text(
                f'{expected}  net48.nupkg\n'
                f'{expected}  dotnet-sdk-8.0.428-linux-x64.tar.gz\n')
            env = {'HOME': str(root / 'home'), 'PATH': '',
                   'DOTNET_ROOT': str(sdk), 'XPR_TOOLS': str(root / 'tools')}
            result = inspect(env, repo, [])
            row = result['candidates'][0]
            self.assertEqual(row['executable'], str(sdk / 'dotnet'))
            self.assertTrue(row['compiler_hashes_match'])
            self.assertFalse(result['runtime_qualified'])
            (sdk / compiler).write_bytes(b'altered')
            self.assertFalse(inspect(env, repo, [])['candidates'][0]
                             ['compiler_hashes_match'])
            # Un nombre correcto no acredita la identidad del paquete.
            archive = root / 'tools/downloads/net48.nupkg'
            archive.parent.mkdir(parents=True)
            archive.write_bytes(b'wrong')
            self.assertFalse(inspect(env, repo, [])['archives'][0]['match'])
            archive.write_bytes(b'valid fixture')
            self.assertTrue(inspect(env, repo, [])['archives'][0]['match'])


if __name__ == '__main__':
    unittest.main(verbosity=2)

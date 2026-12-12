"""Ejercita las rutas reales del instalador con paquetes sintéticos."""
import base64
import hashlib
import io
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tarfile
import tempfile
import unittest
import zipfile

from provisioning import install_node, receive


class InstallPaths(unittest.TestCase):
    @unittest.skipUnless(shutil.which('npm') and shutil.which('node'), 'npm ausente')
    def test_real_npm_install(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            folder = root/'locks/brs'
            folder.mkdir(parents=True)
            payload = root/'payload'
            payload.mkdir()
            tgz = payload/'fixture.tgz'
            meta = {'name': 'x02-fixture', 'version': '1.0.0',
                    'bin': {'brs': 'cli.js'}}
            with tarfile.open(tgz, 'w:gz') as archive:
                for name, data in [('package.json', json.dumps(meta).encode()),
                                   ('cli.js', b'#!/usr/bin/env node\nconsole.log("fixture 1.0.0")\n')]:
                    item = tarfile.TarInfo('package/'+name)
                    item.size = len(data)
                    item.mode = 0o755 if name == 'cli.js' else 0o644
                    archive.addfile(item, io.BytesIO(data))
            package = {'name':'app', 'version':'1.0.0',
                       'dependencies':{'x02-fixture':'1.0.0'}}
            sri = base64.b64encode(hashlib.sha512(tgz.read_bytes()).digest()).decode()
            lock = {'name':'app', 'version':'1.0.0', 'lockfileVersion':3,
                    'requires':True, 'packages':{'':package,
                    'node_modules/x02-fixture': {'version':'1.0.0',
                        'resolved':'https://registry.invalid/x02-fixture/-/x02-fixture-1.0.0.tgz',
                        'integrity':'sha512-'+sri, 'bin':{'brs':'cli.js'}}}}
            (folder/'package.json').write_text(json.dumps(package))
            (folder/'package-lock.json').write_text(json.dumps(lock))
            rows = [{'file':'fixture.tgz','hashes':{'sha512':hashlib.sha512(tgz.read_bytes()).hexdigest()}}]
            receive(rows, payload)
            install_node('brs', root/'locks', root/'new', payload, rows)
            self.assertTrue((root/'new/.xpr/installed.json').is_file())
            self.assertEqual((folder/'package-lock.json').read_bytes(),
                             (root/'new/.xpr/package-lock.json').read_bytes())


if __name__ == '__main__':
    unittest.main(verbosity=2)

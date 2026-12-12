"""Prueba offline sintética, sin versiones de producto ni red."""
import base64
import hashlib
import io
import json
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile
import zipfile


def run(args, cwd, expected=0):
    result = subprocess.run(args, cwd=cwd, text=True, capture_output=True,
                            timeout=30)
    print('COMMAND:', ' '.join(map(str, args)), 'EXIT:', result.returncode)
    print(result.stdout, result.stderr, sep='')
    if (result.returncode == 0) != (expected == 0):
        raise RuntimeError('Unexpected exit status')


def npm_probe(root):
    tarball = root / 'x02-fixture-1.0.0.tgz'
    with tarfile.open(tarball, 'w:gz') as archive:
        data = b'{"name":"x02-fixture","version":"1.0.0"}'
        member = tarfile.TarInfo('package/package.json')
        member.size = len(data)
        archive.addfile(member, io.BytesIO(data))
    sri = 'sha512-' + base64.b64encode(hashlib.sha512(
        tarball.read_bytes()).digest()).decode()
    app = root / 'app'
    app.mkdir()
    (app / 'package.json').write_text(json.dumps({
        'name': 'fixture-app', 'version': '1.0.0',
        'dependencies': {'x02-fixture': '1.0.0'}}))
    lock = {'name': 'fixture-app', 'version': '1.0.0', 'lockfileVersion': 3,
            'requires': True, 'packages': {
                '': {'name': 'fixture-app', 'version': '1.0.0',
                     'dependencies': {'x02-fixture': '1.0.0'}},
                'node_modules/x02-fixture': {'version': '1.0.0',
                    'resolved': 'https://registry.invalid/x02-fixture/-/'
                                'x02-fixture-1.0.0.tgz', 'integrity': sri}}}
    lock_path = app / 'package-lock.json'
    lock_path.write_text(json.dumps(lock))
    original = lock_path.read_bytes()
    options = ['--offline', '--ignore-scripts', '--no-audit', '--no-fund',
               '--cache', str(root / 'npm-cache')]
    run(['npm', 'ci', *options], app, expected=1)
    run(['npm', 'cache', 'add', str(tarball), *options], app)
    run(['npm', 'ci', *options], app)
    assert lock_path.read_bytes() == original
    assert json.loads((app / 'node_modules/x02-fixture/package.json')
                      .read_text())['version'] == '1.0.0'
    print('PASS: npm cache seeded by original tarball; lock unchanged')


def wheel_probe(root):
    wheels = root / 'wheels'
    wheels.mkdir()
    wheel = wheels / 'x02_fixture-1.0.0-py3-none-any.whl'
    prefix = 'x02_fixture-1.0.0.dist-info/'
    with zipfile.ZipFile(wheel, 'w') as archive:
        for name, body in {'x02_fixture.py': 'VALUE = 42\n',
                prefix + 'METADATA': 'Metadata-Version: 2.1\n'
                'Name: x02-fixture\nVersion: 1.0.0\n',
                prefix + 'WHEEL': 'Wheel-Version: 1.0\nRoot-Is-Purelib: true\n'
                'Tag: py3-none-any\n', prefix + 'RECORD': ''}.items():
            archive.writestr(name, body)
    env = root / 'venv'
    run(['uv', 'venv', '--offline', '--python', sys.executable, str(env)], root)
    req = root / 'requirements.txt'
    command = ['uv', 'pip', 'sync', '--offline', '--no-index', '--find-links',
               str(wheels), '--require-hashes', '--python',
               str(env / 'bin/python'), str(req)]
    req.write_text('x02-fixture==1.0.0 --hash=sha256:' + '0'*64 + '\n')
    run(command, root, expected=1)
    req.write_text('x02-fixture==1.0.0 --hash=sha256:' + hashlib.sha256(
        wheel.read_bytes()).hexdigest() + '\n')
    run(command, root)
    run([str(env / 'bin/python'), '-I', '-c',
         'import x02_fixture; assert x02_fixture.VALUE == 42'], root)
    print('PASS: wheel hash enforced, import in independent venv')


if __name__ == '__main__':
    with tempfile.TemporaryDirectory(prefix='x02-probe-') as folder:
        root = Path(folder)
        npm_probe(root)
        wheel_probe(root)

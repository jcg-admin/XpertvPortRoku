"""Prueba registro bloqueado y ruedas locales con uv anfitrión observado."""
import hashlib
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import zipfile


def run(cmd, root, env, expected):
    result = subprocess.run(cmd, cwd=root, env=env, capture_output=True,
                            text=True, timeout=30)
    print('COMMAND:', ' '.join(map(str, cmd)), 'EXIT:', result.returncode)
    print(result.stdout + result.stderr)
    assert (result.returncode == 0) == expected


def main():
    with tempfile.TemporaryDirectory() as d:
        root = Path(d)
        wheels = root/'wheels'
        wheels.mkdir()
        wheel = wheels/'fixture_x02-1.0.0-py3-none-any.whl'
        prefix = 'fixture_x02-1.0.0.dist-info/'
        with zipfile.ZipFile(wheel, 'w') as archive:
            for name, body in {
                'fixture_x02.py':'VALUE=42\n',
                prefix+'METADATA':'Metadata-Version: 2.1\nName: fixture-x02\nVersion: 1.0.0\n',
                prefix+'WHEEL':'Wheel-Version: 1.0\nRoot-Is-Purelib: true\nTag: py3-none-any\n',
                prefix+'RECORD':''}.items():
                archive.writestr(name, body)
        sha = hashlib.sha256(wheel.read_bytes()).hexdigest()
        project = root/'pyproject.toml'
        project.write_text('[project]\nname="test-offline"\nversion="1.0.0"\nrequires-python=">=3.13"\ndependencies=["fixture-x02==1.0.0"]\n[tool.uv]\npackage=false\n')
        lock = root/'uv.lock'
        lock.write_text(f'''version = 1
revision = 3
requires-python = ">=3.13"

[[package]]
name = "fixture-x02"
version = "1.0.0"
source = {{ registry = "https://pypi.org/simple" }}
wheels = [{{ url = "https://files.pythonhosted.org/packages/{wheel.name}", hash = "sha256:{sha}", size = {wheel.stat().st_size} }}]

[[package]]
name = "test-offline"
version = "1.0.0"
source = {{ virtual = "." }}
dependencies = [{{ name = "fixture-x02" }}]
[package.metadata]
requires-dist = [{{ name = "fixture-x02", specifier = "==1.0.0" }}]
''')
        original = lock.read_bytes()
        env = dict(os.environ, UV_CACHE_DIR=str(root/'cache'),
                   UV_PROJECT_ENVIRONMENT=str(root/'venv'), UV_OFFLINE='1',
                   UV_PYTHON_DOWNLOADS='never')
        sync = ['uv','sync','--locked','--offline','--no-build',
                '--python','/usr/bin/python3.13','--find-links',str(wheels)]
        run(sync, root, env, False)
        # Usar un intérprete base, no otro ambiente virtual.
        req = root/'requirements.txt'
        req.write_text(f'fixture-x02==1.0.0 --hash=sha256:{sha}\n')
        run(['uv','pip','sync','--offline','--no-index','--find-links',
             str(wheels),'--require-hashes','--python',
             str(root/'venv/bin/python'),str(req)], root, env, True)
        run(sync, root, env, True)
        assert lock.read_bytes() == original
        run([str(root/'venv/bin/python'),'-I','-c',
             'import fixture_x02; assert fixture_x02.VALUE == 42'],root,env,True)
        # El lock sigue siendo autoridad y debe detectar un proyecto cambiado.
        project.write_text(project.read_text().replace('fixture-x02==1.0.0','fixture-x02==2.0.0'))
        run(sync,root,env,False)
        assert lock.read_bytes() == original
        print('PASS: recepción por hashes + validación locked offline; no cambio del lock')


if __name__ == '__main__':
    main()

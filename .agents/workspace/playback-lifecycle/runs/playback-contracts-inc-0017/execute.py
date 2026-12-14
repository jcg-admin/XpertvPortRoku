"""Ejecuta exclusivamente las cuatro variantes nuevas en raíces privadas."""
import subprocess
import sys
import tempfile
from pathlib import Path


def execute(brs, programs, logs):
    logs.mkdir(parents=True, exist_ok=False)
    for name in ('seek', 'task', 'barrier', 'transport'):
        with tempfile.TemporaryDirectory(prefix='xpr-w01-') as tmp:
            root = Path(tmp)
            p = root/(name+'.brs')
            p.write_bytes((programs/p.name).read_bytes())
            r = subprocess.run([str(brs), '--root', str(root), str(p)],
                               cwd=root, capture_output=True, timeout=30)
            (logs/(name+'.log')).write_bytes(r.stdout)
            (logs/(name+'.err')).write_bytes(r.stderr)
            (logs/(name+'.exit')).write_text(str(r.returncode)+'\n')
            if r.returncode or r.stderr:
                raise RuntimeError(name)


if __name__ == '__main__':
    execute(*(Path(p).resolve() for p in sys.argv[1:]))

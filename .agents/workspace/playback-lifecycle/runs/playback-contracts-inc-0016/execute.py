"""Ejecuta programas materializados en directorios privados independientes."""
import argparse
from pathlib import Path
import shutil
import subprocess

from evaluate import GROUPS


def execute(brs, programs, output):
    output.mkdir(parents=True, exist_ok=False)
    for name in GROUPS:
        private = output / name
        private.mkdir()
        program = private / (name+'.brs')
        shutil.copyfile(programs/(name+'.brs'), program)
        try:
            run = subprocess.run([str(brs), '--root', str(private), str(program)],
                                 cwd=private, capture_output=True, timeout=30)
            stdout, stderr, code = run.stdout, run.stderr, run.returncode
        except subprocess.TimeoutExpired as err:
            stdout, stderr, code = err.stdout or b'', err.stderr or b'', 124
        (output/(name+'.log')).write_bytes(stdout)
        (output/(name+'.err')).write_bytes(stderr)
        (output/(name+'.exit')).write_text(str(code)+'\n')
        print(name, code)


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('brs',type=Path);p.add_argument('programs',type=Path);p.add_argument('output',type=Path)
    a=p.parse_args();execute(a.brs.resolve(),a.programs.resolve(),a.output.resolve())

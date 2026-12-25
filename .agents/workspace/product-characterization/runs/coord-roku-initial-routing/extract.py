"""Extrae sin cambios las rutinas de clasificación y selección inicial."""
from pathlib import Path
import re
import subprocess
import sys

root = sys.argv[1]
rev = '2c05ba767553564dec7bbc4e73866e96effb1d43'
blob = subprocess.check_output(['git', '-C', root, 'show', f'{rev}:XuperTV Roku vmanguangua fixed/components/5ac93.brs'])
parts = []
for symbol in ('VodVariantScore','TryStartVod'):
    match = re.search(rb'^(function|sub) ' + symbol.encode() + rb'\(.*?^end \1\r?\n', blob, re.M|re.S)
    assert match
    parts.append(match[0])
Path('program.brs').write_bytes(b'\n'.join(parts) + Path('doubles.brs').read_bytes())

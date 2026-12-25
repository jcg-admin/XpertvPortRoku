"""Conserva literalmente las rutinas productivas de cada fase."""
from pathlib import Path
import re
import sys

source = Path(sys.argv[1]).read_bytes()
parts = []
for symbol in ('VodVariantScore', 'TryStartVod'):
    match = re.search(rb'^(function|sub) ' + symbol.encode() + rb'\(.*?^end \1\r?\n', source, re.M | re.S)
    assert match, symbol
    parts.append(match[0])
Path(sys.argv[2]).write_bytes(b'\n'.join(parts) + Path('doubles.brs').read_bytes())

"""Extrae rutinas sin modificación desde una revisión explícita."""
import pathlib
import re
import subprocess
import sys

root = sys.argv[1]
base = '507abdf6a521c515f83aeaaf4d85dfdf0ff8888c'
path = 'XuperTV Roku vmanguangua fixed/components/5ac93.brs'
blob = subprocess.check_output(['git', '-C', root, 'show', base + ':' + path])
symbols = ('LaunchVodStream', 'OnSrtParsed', 'SubOff', 'CurPos', 'TryNextVodVariant')
parts = []
for symbol in symbols:
    expr = rb'^(function|sub) ' + symbol.encode() + rb'\(.*?^end \1\r?\n'
    matched = re.search(expr, blob, re.M | re.S)
    assert matched, symbol
    parts.append(matched[0])
pathlib.Path('program.brs').write_bytes(b'\n'.join(parts) + pathlib.Path('doubles.brs').read_bytes())

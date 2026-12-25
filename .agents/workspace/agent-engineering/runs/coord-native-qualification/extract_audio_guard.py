"""Extrae literalmente tres rutinas productivas para el doble local."""
import pathlib
import re
import sys

source, doubles, out = map(pathlib.Path, sys.argv[1:])
data = source.read_bytes()
routines = []
for name in ('AudioKeyPart', 'AudioMenuKey', 'HandleMenuKey'):
    expression = rb'^function ' + name.encode() + rb'\(.*?^end function\r?\n'
    item = re.search(expression, data, re.M | re.S)
    assert item, name
    routines.append(item[0])
out.write_bytes(b'\n'.join(routines) + doubles.read_bytes())

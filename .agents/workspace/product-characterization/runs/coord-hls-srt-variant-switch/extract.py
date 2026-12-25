from pathlib import Path
import re

data = Path('product.brs').read_bytes()
parts = []
for name in ['RetireVodSelection','LaunchVodStream','TryNextVodVariant','OnVodFallbackTimer','OnSrtParsed','CurPos']:
    match = re.search(rb'^(function|sub) ' + name.encode() + rb'\(.*?^end \1\r?\n', data, re.M|re.S)
    assert match, name
    part = match[0]
    if name == 'TryNextVodVariant':
        origin = b'CreateObject("roSGNode", "Timer")'
        assert part.count(origin) == 1
        part = part.replace(origin, b'FakeTimer()')
    parts.append(part)
Path('program.brs').write_bytes(b'\n'.join(parts) + Path('doubles.brs').read_bytes())

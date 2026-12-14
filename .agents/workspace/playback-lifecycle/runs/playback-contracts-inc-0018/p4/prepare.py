"""Genera el contraste P4 con ServeClient y transporte del padre real."""
import hashlib
import json
import re
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
PARENT = 'cb39196cfd412079ae254ce7f6310dc7879bdeca'
PROXY = ('XuperTV Roku vmanguangua fixed/components/Tasks/'
         'TsAudioProxy.brs')
BASE = 'research/worker01/inc-0018/replacement.brs'


def read(path):
    return subprocess.check_output(['git', '-C', str(ROOT), 'show',
                                    PARENT + ':' + path])


def routine(raw, name):
    pattern = (rb'(?im)^(?:function|sub) ' + name.encode() +
               rb'\([^\n]*\n.*?^end (?:function|sub)[ \t]*$')
    match = re.search(pattern, raw, re.S | re.M)
    assert match, name
    return match.group()


def main():
    source, base = read(PROXY), read(BASE)
    names = ('ServeClient', 'ParseHttpUrl', 'IsDigitsOnly', 'ParseLong',
             'LongToStr', 'BuildClientResponseHeaders')
    for name in ('StreamAndPatch', 'SendBytesNonBlocking',
                 'PendingProxyClient', 'ValidProxyRequest'):
        expected = routine(source, name)
        if name == "StreamAndPatch":
            expected = expected.replace(b'workBuf = CreateObject("roByteArray")',
                                        b"workBuf = []")
        assert expected == routine(base, name), name
    old = routine(base, 'Main')
    new = old[:old.index(b'    ReplacementCase(')] + (
        b'    ServeCase(forward,"P4-successor",true,false)\n'
        b'    ServeCase(forward,"P4-failure",false,true)\n'
        b'    ServeCase(forward,"P4-eof",false,false)\nend sub')
    program = base.replace(old, new) + b'\n\n' + b'\n\n'.join(
        routine(source, name) for name in names)
    program += b'\n\n' + (HERE / 'fixture.brs.txt').read_bytes()
    (HERE / 'serve.brs').write_bytes(program.rstrip() + b'\n')
    writes = [{'line': i, 'source': line.strip()}
              for i, line in enumerate(source.decode().splitlines(), 1)
              if re.search(r'\bm\.top\.error\s*=', line, re.I)]
    assert len(writes) == 2
    (HERE / 'source.json').write_text(json.dumps({
        'parent': PARENT, 'path': PROXY,
        'sha256': hashlib.sha256(source).hexdigest(),
        'error_assignments': writes,
        'substitution': 'StreamAndPatch: roByteArray replaced by array',
        'exact_routines': list(names) + [
            'SendBytesNonBlocking', 'PendingProxyClient', 'ValidProxyRequest'],
        'doubles': ['socket', 'upstream response', 'SendStringAll',
                    'ReadClientHeaders', 'listener availability']
    }, indent=2) + '\n')


if __name__ == '__main__':
    main()

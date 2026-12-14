"""Genera una variante acotada a partir del arnés y las rutinas vigentes."""
import hashlib
import re
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
PARENT = 'cca24c246f7980c19be9d64c715532a2c3b07893'
PROXY = ('XuperTV Roku vmanguangua fixed/components/Tasks/'
         'TsAudioProxy.brs')
BASE = 'research/worker01/inc-0017/programs/transport.brs'


def git_blob(path):
    return subprocess.check_output(['git', '-C', str(ROOT), 'show',
                                    PARENT + ':' + path])


def routine(raw, name):
    match = re.search(rb'(?im)^(?:function|sub) ' + name.encode() +
                      rb'\([^\n]*\n.*?^end (?:function|sub)[ \t]*$',
                      raw, re.S | re.M)
    assert match, name
    return match.group()


def main():
    base = git_blob(BASE)
    proxy = git_blob(PROXY)
    assert hashlib.sha256(base).hexdigest() == (
        '2c8d404270fc131a05242d2a0ce9160a1d20642068c7d0e39b9929bd435e06e9')
    for name in ('SendBytesNonBlocking', 'ScanAndPatchChunk'):
        assert routine(base, name) == routine(proxy, name)
    old = routine(base, 'Main')
    arrays = old[:old.index(b'    reverse = []')]
    main = arrays + (b'    ReplacementCase(forward,"GET /current HTTP/1.1","P3-valid")\n'
                     b'    ReplacementCase(forward,"GET /retired HTTP/1.1","P3-retired")\nend sub')
    program = base.replace(old, main)
    program += b'\n' + b'\n\n'.join(routine(proxy, n) for n in
                                     ('ValidProxyRequest', 'PendingProxyClient'))
    program += b'\n\n' + (HERE / 'fixture.brs.txt').read_bytes()
    (HERE / 'replacement.brs').write_bytes(program.rstrip() + b'\n')


if __name__ == '__main__':
    main()

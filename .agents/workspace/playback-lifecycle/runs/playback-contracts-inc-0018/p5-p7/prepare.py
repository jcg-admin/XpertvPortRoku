"""Extrae fronteras productivas de la revisión candidata reconocida."""
import hashlib
import json
import re
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
PARENT = 'd5c8cd5ab2c7a86a16d461466690dcbac5860406'
PREFIX = 'XuperTV Roku vmanguangua fixed/components/'


def read(path):
    return subprocess.check_output(['git', '-C', str(ROOT), 'show',
                                    PARENT + ':' + PREFIX + path])


def routine(raw, name):
    pattern = (rb'(?im)^(?:function|sub) ' + name.encode() +
               rb'\([^\n]*\n.*?^end (?:function|sub)[ \t]*$')
    match = re.search(pattern, raw, re.S | re.M)
    assert match, name
    return match.group()


def main():
    proxy = read('Tasks/TsAudioProxy.brs')
    player = read('5ac93.brs')
    run = routine(proxy, 'RunTsProxy')
    loop = run[run.index(b'    while not m.stopFlag'):]
    names = ('StopTsProxy', 'OnTsProxyReady', 'OnTsProxyError',
             'OnBridgeSessionResult')
    routines = [routine(player, name) for name in names]
    wrapper = (b'sub RunOuterBoundary()\n    listener = m.listener\n'
               b'    mp = invalid\n    boundPort = 8889\n' + loop)
    program = b'\n\n'.join([wrapper, *routines,
                            (HERE / 'fixture.brs.txt').read_bytes()])
    (HERE / 'boundary.brs').write_bytes(program.rstrip() + b'\n')
    (HERE / 'source.json').write_text(json.dumps({
        'parent': PARENT,
        'sources': {PREFIX + 'Tasks/TsAudioProxy.brs':
                    hashlib.sha256(proxy).hexdigest(),
                    PREFIX + '5ac93.brs': hashlib.sha256(player).hexdigest()},
        'outer_loop_sha256': hashlib.sha256(loop).hexdigest(),
        'routines': {name: hashlib.sha256(body).hexdigest()
                     for name, body in zip(names, routines)},
        'boundaries': ['RunTsProxy: exact loop and cleanup, synthetic setup',
                       'ServeClient: return/stop double, no transport',
                       'ProxyWait: bounded synthetic stop',
                       'Task and event objects: doubles',
                       'PlayUrl, FlashAV, SetVodPlaybackState: effect doubles'],
        'static_only': ['OnVideoState', 'StartTsAudioProxy', 'ProxyWait']
    }, indent=2) + '\n')


if __name__ == '__main__':
    main()

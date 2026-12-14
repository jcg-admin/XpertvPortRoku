"""Extrae rutinas exactas y la frontera de publicación PMT."""
import hashlib
import json
import re
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
PARENT = '2263602b81c4afe70f02f4d38214cc0bbae24234'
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
    paths = ['5ac93.brs', 'Tasks/BridgeTask.brs', 'Tasks/BridgeTask.xml',
             'Tasks/TsAudioProxy.brs', 'Tasks/TsAudioProxy.xml']
    sources = {p: read(p) for p in paths}
    names = ['TryStartVodViaBridge', 'OnBridgeSessionResult',
             'RetireVodSelection', 'TryNextVodVariant', 'LaunchVodStream',
             'OnVideoState', 'StopTsProxy', 'OnTsProxyTracks',
             'StartTsAudioProxy', 'OnTsProxyReady']
    routines = {n: routine(sources[paths[0]], n) for n in names}
    transforms = {'TryStartVodViaBridge': b'BridgeTask',
                  'TryNextVodVariant': b'Timer',
                  'StartTsAudioProxy': b'TsAudioProxy'}
    program = dict(routines)
    for name, kind in transforms.items():
        original = b'CreateObject("roSGNode", "' + kind + b'")'
        assert program[name].count(original) == 1
        program[name] = program[name].replace(original,
            b'MockTask("' + kind + b'")')
    (HERE / 'boundary.brs').write_bytes(b'\n\n'.join(
        [*program.values(), (HERE / 'fixture.brs.txt').read_bytes()]).rstrip() + b'\n')
    data = {'parent': PARENT,
            'sources': {PREFIX+p: hashlib.sha256(b).hexdigest()
                        for p, b in sources.items()},
            'routines': {n: hashlib.sha256(b).hexdigest()
                         for n, b in routines.items()},
            'transformed_routines': {n: hashlib.sha256(program[n]).hexdigest()
                                     for n in transforms},
            'transformations': {n: 'CreateObject roSGNode -> MockTask ' + k.decode()
                                for n,k in transforms.items()},
            'limits': ['Nodos y eventos sintéticos, no scheduler nativo',
                       'PlayUrl, StopPcBridge y funciones auxiliares son dobles',
                       'LaunchVodStream ensayado con formato hls no proxy']}
    (HERE / 'source.json').write_text(json.dumps(data, indent=2) + '\n')


if __name__ == '__main__':
    main()

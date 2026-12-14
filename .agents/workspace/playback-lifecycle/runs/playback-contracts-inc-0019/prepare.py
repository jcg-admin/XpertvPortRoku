"""Extrae rutinas exactas y la frontera de publicación PMT."""
import hashlib
import json
import re
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
PARENT = '9eceb88be161890665d47d53319ee991c1ee71dd'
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
    names = ['OnBridgeSessionResult', 'RetireVodSelection', 'StopTsProxy',
             'OnTsProxyReady', 'OnTsProxyTracks']
    routines = {n: routine(sources[paths[0]], n) for n in names}
    proxy = sources[paths[3]]
    start = proxy.index(b'    trackList = []\n')
    end = proxy.index(b'\nend sub', start)
    publication = proxy[start:end]
    wrapper = (b'sub PublishBoundary(audioEntries as Object, '
               b'pickIdx as Integer)\n    audioCount = audioEntries.Count()\n'
               + publication + b'\nend sub')
    program = b'\n\n'.join([*routines.values(), wrapper,
                            (HERE / 'fixture.brs.txt').read_bytes()])
    (HERE / 'boundary.brs').write_bytes(program.rstrip() + b'\n')
    data = {'parent': PARENT,
            'sources': {PREFIX+p: hashlib.sha256(b).hexdigest()
                        for p, b in sources.items()},
            'routines': {n: hashlib.sha256(b).hexdigest()
                         for n, b in routines.items()},
            'publication_sha256': hashlib.sha256(publication).hexdigest(),
            'limits': ['Publicación PMT exacta; entradas de audio preparadas',
                       'StopPcBridge, StopVodDurTask y PlayUrl son dobles',
                       'No se ejecuta RunBridgeTask ni SceneGraph nativo']}
    (HERE / 'source.json').write_text(json.dumps(data, indent=2) + '\n')


if __name__ == '__main__':
    main()

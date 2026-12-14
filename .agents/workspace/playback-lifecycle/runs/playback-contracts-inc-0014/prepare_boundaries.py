"""Caracteriza consumidores de CP10 y cabeceras con dobles explícitos."""
import argparse
import hashlib
import json
from pathlib import Path
from probe_transitions import MEDIA, CHANNEL, extract

HERE = Path(__file__).resolve().parent


def prepare(repo, output):
    output.mkdir(parents=True, exist_ok=False)
    player = (repo/(CHANNEL+'components/5ac93.brs')).read_bytes()
    vod = (repo/(CHANNEL+'components/Tasks/VodDurTask.brs')).read_bytes()
    util = (repo/(CHANNEL+'source/d29a3.brs')).read_bytes()
    read = MEDIA.routine(vod, 'ReadVodRange')
    # Mismos consumidores y validaciones, sustituciones sólo de I/O nativo.
    substitutions = {
        b'wait(100, port)': b'FakeWait(100, port)',
        b'type(msg) = "roUrlEvent"': b'type(msg) = "roAssociativeArray"',
        b'CreateObject("roFileSystem").Stat(outPath)': b'm.testInfo',
        b'data = CreateObject("roByteArray")\n                    if not data.ReadFile(outPath) then return invalid':
        b'data = m.testData\n                    if not m.testReadOk then return invalid',
    }
    for old, new in substitutions.items():
        assert read.count(old) == 1
        read = read.replace(old, new)
    common = MEDIA.routine(util, 'SafeStr')
    read += b'\n' + MEDIA.routine(vod, 'VodRangeTotal') + b'\n' + common
    read += b'\n' + (HERE/'vod-header-harness.brs.txt').read_bytes()
    (output/'vod-headers.brs').write_bytes(read)
    cp = extract(player, ('CurPos','ApplyAudioChoice','SwitchVodVariantByIndex',
                          'TryStartVodViaBridge'))
    old = b'CreateObject("roSGNode", "BridgeTask")'
    assert cp.count(old) == 1
    cp = cp.replace(old, b'MockBridgeTask()')
    cp += b'\n' + common + b'\n' + (HERE/'curpos-consumer-harness.brs.txt').read_bytes()
    (output/'curpos-consumer.brs').write_bytes(cp)
    (output/'manifest.json').write_text(json.dumps({
        'source_sha256': {n:hashlib.sha256(b).hexdigest() for n,b in [('player',player),('vod',vod),('util',util)]},
        'programs': {p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(output.glob('*.brs'))},
        'substitutions': [x.decode() for x in substitutions],
        'bridge_substitution': old.decode(), 'limits':'sin roUrlTransfer, SceneGraph ni transporte nativos'},indent=2)+'\n')

if __name__ == '__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('repo',type=Path)
    p.add_argument('output',type=Path)
    a=p.parse_args();prepare(a.repo,a.output)

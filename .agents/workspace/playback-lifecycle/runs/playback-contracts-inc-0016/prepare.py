"""Extrae rutinas reales y materializa casos SK/AT/AS sobre inc-0015."""
import argparse
import hashlib
import json
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(HERE.parent / 'inc-0014'))
from probe_transitions import CHANNEL, MEDIA, extract, prepare, source

PARENT = 'c6dd83cfda8fc5003c63d71f910fa448dbb8cd66'


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def build(repo, output):
    output.mkdir(parents=True, exist_ok=False)
    paths = [CHANNEL+'components/5ac93.brs',
             CHANNEL+'components/Tasks/TsAudioProxy.brs',
             CHANNEL+'source/d29a3.brs', CHANNEL+'source/b540f.brs']
    player, proxy, util, misc = [source(repo, p, PARENT) for p in paths]
    names = ('SwitchVodVariantByIndex', 'ApplyAudioChoice', 'CurPos',
             'TryStartVodViaBridge', 'OnControlChanged', 'OnChannelCodeSet',
             'OnVideoState', 'RetireVodSelection', 'OnVodContentSet',
             'TryNextVodVariant', 'OnVodFallbackTimer', 'OnBridgeSessionResult',
             'StopTsProxy')
    bodies = extract(player, names)
    replacements = {b'CreateObject("roSGNode", "BridgeTask")': b'MockTask("BridgeTask")',
                    b'CreateObject("roSGNode", "Timer")': b'MockTask("Timer")'}
    for a, b in replacements.items():
        assert bodies.count(a) == 1
        bodies = bodies.replace(a, b)
    helpers = extract(util, ('SafeStr', 'IsValidStr'))
    (output/'seek.brs').write_bytes(bodies+b'\n'+helpers+b'\n'+(HERE/'seek-harness.brs.txt').read_bytes())
    # Se reutiliza la extracción y los dobles visuales del arnés integrado.
    base = output/'base'; prepare(repo, PARENT, base)
    menu = (base/'menu.brs').read_bytes()
    for name in ('StartTsAudioProxy','StopTsProxy','OnTsProxyReady','OnTsProxyError','OnVodDurDone','LaunchVodStream'):
        body = MEDIA.routine(player, name)
        if name == 'StartTsAudioProxy':
            body = body.replace(b'CreateObject("roSGNode", "TsAudioProxy")', b'MockProxyTask()')
        menu += b'\n'+body+b'\n'
    # Selección de variante y transporte multimedia siguen siendo fronteras.
    menu += b'\n'+MEDIA.routine(player,'VodAudioPenalty')+b'\n' if b'function VodAudioPenalty(' in player else b'\n'+MEDIA.routine(misc,'VodAudioPenalty')+b'\n'
    menu = menu.replace(MEDIA.routine(menu,'Main'), (HERE/'task-main.brs.txt').read_bytes())
    (output/'task.brs').write_bytes(menu)
    # Inyección explícita en la frontera de lectura, no una propiedad nativa.
    anchor = b'selIdx = src.selectedAudioIdx'
    assert menu.count(anchor) == 1
    mixed = menu.replace(anchor,b'selIdx = ReadIndexAtBarrier(src)')
    mixed = mixed.replace(MEDIA.routine(mixed,'Main'), (HERE/'barrier-main.brs.txt').read_bytes())
    (output/'barrier.brs').write_bytes(mixed)
    transport = (base/'transport.brs').read_bytes()
    transport = transport.replace(MEDIA.routine(transport,'Main'), (HERE/'transport-main.brs.txt').read_bytes().replace(b'FIXTURE_ARRAYS', b''.join(MEDIA.array(n,(HERE.parent/p).read_bytes()[:564]).encode() for n,p in [('forward','inc-0011/audio-originals/forward.ts'),('reverse','inc-0011/audio-originals/reverse.ts'),('remaining','inc-0012/audio-originals/remaining.ts'),('videoOnly','inc-0007/originals/a.ts')])) )
    transport = transport.replace(MEDIA.routine(transport,'StreamCase'),(HERE/'transport-case.brs.txt').read_bytes())
    transport = transport.replace(MEDIA.routine(transport,'writeObserved'),(HERE/'send.brs.txt').read_bytes())
    (output/'transport.brs').write_bytes(transport)
    manifest = {'revision':PARENT,'sources':{p:sha(b) for p,b in zip(paths,(player,proxy,util,misc))},'programs':{p.name:sha(p.read_bytes()) for p in sorted(output.glob('*.brs'))},'fixtures':json.loads((base/'manifest.json').read_text())['fixtures'],'video_fixture_sha256':sha((HERE.parent/'inc-0007/originals/a.ts').read_bytes()),'substitutions':['CreateObject BridgeTask/Timer/TsAudioProxy -> mocks','workBuf roByteArray -> array (existing harness)','barrier.brs only: selectedAudioIdx read -> ReadIndexAtBarrier; simulated interleaving'], 'seek_routines':{n:sha(MEDIA.routine(player,n)) for n in names}}
    (output/'manifest.json').write_text(json.dumps(manifest,indent=2,sort_keys=True)+'\n')

if __name__ == '__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('repo',type=Path);p.add_argument('output',type=Path);a=p.parse_args();build(a.repo.resolve(),a.output.resolve())

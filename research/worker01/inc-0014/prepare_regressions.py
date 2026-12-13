"""Reutiliza los consumidores históricos sin alterar su evidencia."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess
from probe_transitions import MEDIA, CHANNEL, extract

HERE = Path(__file__).resolve().parent


def prepare(repo, output):
    output.mkdir(parents=True, exist_ok=False)
    stage = output / 'stage'
    prior = repo / 'research/worker01/inc-0012'
    dest = stage / 'research/worker01/inc-0012'
    shutil.copytree(prior, dest)
    patch = repo / 'research/worker01/inc-0013/audio-observation.patch'
    subprocess.run(['git', 'apply', '--no-index', str(patch)], cwd=stage,
                   check=True)
    player = (repo / (CHANNEL + 'components/5ac93.brs')).read_bytes()
    proxy = (repo / (CHANNEL + 'components/Tasks/TsAudioProxy.brs')).read_bytes()
    pmt = (dest/'programs/audio-pmt-transition.brs').read_bytes()
    pmt = pmt.replace(MEDIA.routine(pmt, 'PatchPmtPacket'),
                      MEDIA.routine(proxy, 'PatchPmtPacket'))
    # Un nuevo paquete idéntico al original, no uno ya parcheado.
    forward = (repo/'research/worker01/inc-0011/audio-originals/forward.ts').read_bytes()[:564]
    repeat = MEDIA.array('repeatForward', forward).encode()
    pmt = pmt.replace(b'    InitializeParser()\n    ObserveParser("P01-first-forward", forward, 376)',
                      repeat + b'    InitializeParser()\n    ObserveParser("P01-first-forward", forward, 376)\n    ObserveParser("P06-repeat-forward", repeatForward, 376)')
    (output/'pmt.brs').write_bytes(pmt)
    audio = (dest/'programs/audio-choice.brs').read_bytes()
    for name in ('GetAudioChoices', 'OnTsProxyTracks'):
        audio = audio.replace(MEDIA.routine(audio, name), MEDIA.routine(player, name))
    # El doble de la Task debe exponer el campo ya declarado en su XML.
    original = MEDIA.routine(audio, 'NewEvent')
    fixed = original.replace(b'    return {node:', b'    if type(payload) = "String" or type(payload) = "roString" then node.detectedTracksJson = payload\n    return {node:')
    assert original != fixed
    audio = audio.replace(original, fixed)
    (output/'audio.brs').write_bytes(audio)
    # Adaptación exclusiva del doble histórico del consumidor de Task.
    historical = (repo/'research/player_integration.py').read_text()
    historical = historical.replace('    OnTsProxyTracks(current)\n', '    current.node.detectedTracksJson = current.data\n    OnTsProxyTracks(current)\n')
    historical = historical.replace('from audio import APP, BRS, check, run',
                                    'import os, sys\nsys.path.insert(0, os.environ["XPR_RESEARCH"])\nfrom audio import APP, BRS, check, run')
    (output/'player_integration_adapted.py').write_text(historical)
    (output/'manifest.json').write_text(json.dumps({n:hashlib.sha256((output/n).read_bytes()).hexdigest() for n in ('pmt.brs','audio.brs','player_integration_adapted.py')},indent=2)+'\n')

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('repo', type=Path)
    parser.add_argument('output', type=Path)
    a = parser.parse_args()
    prepare(a.repo, a.output)

"""Genera pruebas de frontera con cuerpos BRS reales y datos preservados."""
import argparse
import hashlib
import importlib.util
import json
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
SPEC = importlib.util.spec_from_file_location(
    'prepare_media_probes', HERE.parent / 'inc-0010/prepare_media_probes.py')
MEDIA = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MEDIA)
LOCAL = 'fe9a883e8cad53415a716e5a06559ab9873a16ac'
INTEGRATED = 'dc8bc37924c147cc3ceeca4de5ad22054a7c01dd'
PREFIX = 'XuperTV Roku vmanguangua fixed/'
PLAYER = PREFIX + 'components/5ac93.brs'
UTIL = PREFIX + 'source/d29a3.brs'
PROXY = PREFIX + 'components/Tasks/TsAudioProxy.brs'
PLAYER_NAMES = ('GetAudioChoices', 'ApplyAudioChoice', 'OnTsProxyTracks',
                'OnAvailableAudioTracks', 'AutoSelectSpanishAudio',
                'GetActiveAudioTrackId', 'VodVariantAudioTokens',
                'AudioTokenPenalty', 'CurPos', 'LangName', 'SingleLangName',
                'VodVariantLabel')
PROXY_NAMES = ('ScanAndPatchChunk', 'ParsePatPmtPid', 'PatchPmtPacket',
               'ValidDescriptors', 'IsAudioEs', 'ExtractIso639Lang',
               'ProxyAudioPenalty', 'BuildMpeg2CrcTable',
               'ComputeMpeg2Crc32', 'LongToInt')


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def git(repo, *args):
    return subprocess.check_output(['git', '-C', str(repo), *args], timeout=30)


def prepare(local, integrated, output, report):
    source = {}
    identities = {}
    for path in (PLAYER, UTIL, PROXY,
                 PREFIX + 'components/Tasks/TsAudioProxy.xml'):
        raw = git(local, 'show', LOCAL + ':' + path)
        assert raw == git(integrated, 'show', INTEGRATED + ':' + path), path
        source[path] = raw
        identities[path] = {'bytes': len(raw), 'sha256': sha(raw)}
    for name in ('forward.ts', 'reverse.ts'):
        path = 'research/worker01/inc-0011/audio-originals/' + name
        assert git(local, 'show', LOCAL + ':' + path) == git(
            integrated, 'show', INTEGRATED + ':' + path)
    output.mkdir(parents=True, exist_ok=False)
    prior = HERE.parent / 'inc-0011/audio-originals'
    fixtures = {'forward': prior / 'forward.ts', 'reverse': prior / 'reverse.ts',
                'remaining': HERE / 'audio-originals/remaining.ts'}
    observations = json.loads((HERE / 'audio-transition-results.json').read_text())
    raw_fixtures = {n: p.read_bytes() for n, p in fixtures.items()}
    literal_functions = []
    for name, raw in raw_fixtures.items():
        record = observations['observations'][name]
        assert sha(raw) == record['sha256']
        tracks = [{'idx': t['ordinal'], 'pid': t['pid'], 'lang': t['languages'][0]}
                  for t in record['pmt_sections'][0]['tracks']]
        # Datos de PMT observados, no implementación de selección.
        text = json.dumps(tracks, separators=(',', ':')).replace('"', '""')
        literal_functions.append(f'function {name.title()}Json() as String\n'
                                 f'    return "{text}"\nend function\n')
    bodies = {n: MEDIA.routine(source[PLAYER], n) for n in PLAYER_NAMES}
    bodies['SafeStr'] = MEDIA.routine(source[UTIL], 'SafeStr')
    player = (b'\n\n'.join(bodies.values()) + b'\n\n' +
              '\n'.join(literal_functions).encode() + b'\n' +
              (HERE / 'player-harness.brs.txt').read_bytes())
    (output / 'audio-choice.brs').write_bytes(player)
    programs = {'audio-choice.brs': {'sha256': sha(player),
                'routines': {n: sha(b) for n, b in bodies.items()},
                'cases': [f'A{i:02}' for i in range(1, 11)]}}
    bodies = {n: MEDIA.routine(source[PROXY], n) for n in PROXY_NAMES}
    main = '''sub InitializeParser()
    m.crcTable = BuildMpeg2CrcTable()
    m.pmtPid = -1
    m.targetAudioIdx = 0
    m.varTokens = []
    m.reportedPmt = false
    m.top = {selectedAudioIdx: -1, detectedTracksJson: ""}
end sub
sub ObserveParser(name, raw, offset)
    ScanAndPatchChunk(raw, raw.Count())
    packet = []
    for i = offset to offset + 187
        packet.Push(raw[i])
    end for
    print "@" + FormatJson({id: name, reported: m.reportedPmt, tracks: m.top.detectedTracksJson, selected: m.top.selectedAudioIdx, pmtPacket: packet})
end sub
sub Main()
'''
    # Los 3 paquetes de cada medio incluyen SDT, PAT y PMT.
    for idx, name in enumerate(('forward', 'reverse', 'remaining')):
        offset = observations['observations'][name]['pmt_sections'][0]['offset']
        main += MEDIA.array(name, raw_fixtures[name][:offset + 188])
    main += '''    InitializeParser()
    ObserveParser("P01-first-forward", forward, 376)
    ' Entrega consecutiva en el mismo contexto de prueba, no transporte real.
    ObserveParser("P02-same-task-reverse", reverse, 376)
    ObserveParser("P03-same-task-remaining", remaining, 376)
'''
    for name in ('reverse', 'remaining'):
        main += MEDIA.array('fresh' + name, raw_fixtures[name][:564])
    main += '''    InitializeParser()
    ObserveParser("P04-fresh-reverse", freshreverse, 376)
    InitializeParser()
    ObserveParser("P05-fresh-remaining", freshremaining, 376)
end sub
'''
    proxy = b'\n\n'.join(bodies.values()) + b'\n\n' + main.encode()
    (output / 'audio-pmt-transition.brs').write_bytes(proxy)
    programs['audio-pmt-transition.brs'] = {'sha256': sha(proxy),
        'routines': {n: sha(b) for n, b in bodies.items()},
        'cases': [f'P{i:02}' for i in range(1, 6)]}
    report.write_text(json.dumps({'local': LOCAL, 'integrated': INTEGRATED,
        'source_identities': identities, 'fixtures': {n: sha(b) for n, b in raw_fixtures.items()},
        'programs': programs, 'state': 'prepared_not_executed',
        'limits': ['AA doubles at Video/node/event and playback boundaries',
                   'native identifiers synthetic, not derived from PID',
                   'no actual task scheduler, transport, or native SceneGraph',
                   'direct ApplyAudioChoice with stale choice does not establish UI reachability']},
        sort_keys=True, indent=2) + '\n')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('local', 'integrated', 'output', 'report'):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    prepare(args.local, args.integrated, args.output, args.report)

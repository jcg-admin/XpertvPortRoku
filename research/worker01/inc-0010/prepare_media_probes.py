"""Preparar rutinas reales para los medios preservados, sin ejecutar modelos."""
import argparse
import hashlib
import json
import re
import subprocess
from pathlib import Path

PREFIX = 'XuperTV Roku vmanguangua fixed/components/'
LOCAL = '3c4e71def0b9e58a867e843d29bb7f39597b15a0'
INTEGRATED = 'fa457fcc2133bd1cda2fe586c27dec037a9c1e6d'


def sha(data):
    return hashlib.sha256(data).hexdigest()


def git(repo, *args):
    return subprocess.check_output(['git', '-C', str(repo), *args], timeout=30)


def routine(source, name):
    match = re.search(rb'(?im)^(sub|function) ' + name.encode() +
                      rb'\([^\r\n]*\)[^\r\n]*\r?\n.*?^end \1[^\r\n]*',
                      source, re.S | re.M)
    if not match:
        raise ValueError('Rutina no encontrada: ' + name)
    return match.group(0)


def array(name, data):
    # Evitar una única línea de cientos de miles de literales.
    lines = [f'    {name} = []']
    for start in range(0, len(data), 188):
        part = json.dumps(list(data[start:start + 188]))
        lines.extend([f'    for each value in {part}',
                      f'        {name}.Push(value)', '    end for'])
    return '\n'.join(lines) + '\n'


def prepare(local, integrated, output, report):
    output.mkdir(parents=True, exist_ok=False)
    sources = {}
    raw_sources = {}
    for name in ('Tasks/TsAudioProxy.brs', 'Tasks/VodDurTask.brs',
                 'Tasks/68d2f.brs', '5ac93.brs', 'Tasks/BridgeTask.brs'):
        path = PREFIX + name
        raw = git(local, 'show', LOCAL + ':' + path)
        if raw != git(integrated, 'show', INTEGRATED + ':' + path):
            raise ValueError('Preimagen distinta: ' + path)
        sources[path] = dict(sha256=sha(raw), size=len(raw))
        raw_sources[name] = raw
    fixtures = {}
    fixture_data = {}
    for relative in ('inc-0007/originals/gap.ts',
                     'inc-0007/originals/wide-pmt.ts',
                     'inc-0008/originals/a92/index.m3u8',
                     'inc-0008/originals/b90/index.m3u8',
                     'inc-0008/originals/b92/index.m3u8',
                     'inc-0008/originals/a92/s092.ts',
                     'inc-0008/originals/b92/s092.ts'):
        path = 'research/worker01/' + relative
        raw = git(local, 'show', LOCAL + ':' + path)
        if raw != git(integrated, 'show', INTEGRATED + ':' + path):
            raise ValueError('Fixture distinto: ' + path)
        fixtures[path] = dict(sha256=sha(raw), size=len(raw))
        fixture_data[relative] = raw
    pmt = fixture_data['inc-0007/originals/wide-pmt.ts'][:752]
    gap = fixture_data['inc-0007/originals/gap.ts']
    head, tail = gap[:65536], gap[-131072:]
    plans = {}
    specs = [
        ('fragmented-pmt', 'Tasks/TsAudioProxy.brs',
         ('ScanAndPatchChunk', 'ParsePatPmtPid', 'PatchPmtPacket',
          'ValidDescriptors', 'IsAudioEs', 'ExtractIso639Lang',
          'ProxyAudioPenalty', 'BuildMpeg2CrcTable', 'ComputeMpeg2Crc32',
          'LongToInt'),
         'sub Main()\n    m.crcTable = BuildMpeg2CrcTable()\n'
         '    m.pmtPid = -1\n    m.targetAudioIdx = 1\n'
         '    m.varTokens = []\n    m.reportedPmt = false\n'
         '    m.top = {selectedAudioIdx: -1, detectedTracksJson: ""}\n' +
         array('buf', pmt) + array('before', pmt) +
         '    ScanAndPatchChunk(buf, buf.Count())\n'
         '    changed = 0\n    for i = 0 to buf.Count() - 1\n'
         '        if buf[i] <> before[i] then changed = changed + 1\n'
         '    end for\n'
         '    print FormatJson({changed: changed, pmtPid: m.pmtPid, '
         'reported: m.reportedPmt, tracks: m.top.detectedTracksJson})\nend sub\n',
         {'changed': 0, 'pmtPid': 4096, 'reported': False, 'tracks': ''}),
        ('unsampled-pts', 'Tasks/VodDurTask.brs',
         ('VodPtsSeconds', 'ExtractPtsFromTs', 'VodVideoPts'),
         'sub Main()\n' + array('head', head) + array('tail', tail) +
         '    a = ExtractPtsFromTs(head, true, -1)\n'
         '    if a = invalid\n        print "HEAD_INVALID"\n        return\n    end if\n'
         '    b = ExtractPtsFromTs(tail, false, a.pid)\n'
         '    if b = invalid\n        print "TAIL_INVALID"\n        return\n    end if\n'
         '    print FormatJson({pid: a.pid, firstPts: a.pts.ToStr(), '
         'lastPts: b.pts.ToStr(), seconds: VodPtsSeconds(a.pts, b.pts)})\nend sub\n',
         'Observe real parser; no positive duration authorized solely by extreme samples')]
    for name, source, names, harness, expected in specs:
        bodies = {n: routine(raw_sources[source], n) for n in names}
        code = b'\n\n'.join(bodies.values()) + b'\n\n' + harness.encode()
        (output / (name + '.brs')).write_bytes(code)
        plans[name] = dict(program_sha256=sha(code), source=PREFIX + source,
                           routines={n: sha(b) for n, b in bodies.items()},
                           observation=expected, runtime='not executed')
    result = dict(local=LOCAL, integrated=INTEGRATED, source_identities=sources,
                  fixtures=fixtures, samples={'PMT_prefix': sha(pmt),
                    'head_65536': sha(head), 'tail_131072': sha(tail)},
                  probes=plans, R01='reuse captured windows; no product execution',
                  R05='PMT track reporting only; SceneGraph selection separate',
                  limits=['real extracted routines with synthetic harness context',
                          'no actual transport, native SceneGraph or RunVodDur execution'])
    report.write_text(json.dumps(result, indent=2, sort_keys=True) + '\n')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('local', 'integrated', 'output', 'report'):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    prepare(args.local, args.integrated, args.output, args.report)

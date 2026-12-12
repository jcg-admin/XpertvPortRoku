"""Prepara arneses sobre fuentes Git reales; ejecución solo con brs fijado."""
import argparse
import ast
import hashlib
import json
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
BASE = '1c03939ffd9e06398843fd80c1218ef7a98b277f'
CANDIDATE = 'f98d73a3a4a01d18647638850edab90f7550d0e6'
APP = 'XuperTV Roku vmanguangua fixed/components/'
PLAYER = APP + '5ac93.brs'
VOD = APP + 'Tasks/VodDurTask.brs'


def sha(data):
    return hashlib.sha256(data).hexdigest()


def source(repo, ref, path):
    return subprocess.check_output(['git', '-C', str(repo), 'show', f'{ref}:{path}'])


def routine(raw, name):
    pattern = rf'(?im)^(?:sub|function) {name}\(.*?^end (?:sub|function)\s*$'
    return re.search(pattern, raw.decode(), re.S | re.M).group()


def mock_source():
    path = ROOT / 'research/worker01/bridge_runtime.py'
    for node in ast.parse(path.read_text()).body:
        if isinstance(node, ast.Assign) and any(
                isinstance(t, ast.Name) and t.id == 'MOCK' for t in node.targets):
            return ast.literal_eval(node.value)
    raise ValueError('No se localizó el arnés anterior')


VOD_MOCK = '''
function SafeStr(value)
    return value
end function
function FetchVodRange(url, headers, lo, hi)
    if lo = 0& then return {total: 262144&, data: {pts: 90000&, pid: 256}, etag: "a"}
    if m.cancelTail then m.top.cancelled = true
    return {total: 262144&, data: {pts: 8190000&, pid: 256}, etag: m.tailTag}
end function
function ExtractPtsFromTs(data, wantFirst, selected)
    return data
end function
sub Main()
    for each scenario in [0, 1, 2]
        m.top = {url: "synthetic", cancelled: false, headers: {}, duration: 0}
        m.tailTag = "a"
        if scenario = 1 then m.tailTag = "b"
        m.cancelTail = scenario = 2
        RunVodDur()
        print "@" + m.top.duration.ToStr()
    end for
end sub
'''


def prepare(repo, dest, integrated_repo=None, integrated_ref=None):
    dest.mkdir(parents=True, exist_ok=True)
    programs = []
    expected = [[0, '', '', True], [1, 'known', 'producer-A', True]]
    for name, ref in [('r02-baseline', BASE), ('r02-candidate', CANDIDATE)]:
        raw = source(repo, ref, PLAYER)
        programs.append((name, ref, PLAYER, raw, routine(raw, 'OnControlChanged') + '\n' + mock_source(), expected))
    raw = source(repo, CANDIDATE, VOD)
    programs.append(('r04-candidate', CANDIDATE, VOD, raw,
                     routine(raw, 'RunVodDur') + '\n' + routine(raw, 'VodPtsSeconds') + '\n' + VOD_MOCK, [90, 0, 0]))
    if integrated_repo and integrated_ref:
        # Verifica si los arneses de W01 también corresponden a los blobs integrados.
        for name, ref, path, raw, program, oracle in programs[1:]:
            assert source(integrated_repo, integrated_ref, path) == raw, path
    result = []
    for name, ref, path, raw, program, oracle in programs:
        target = dest / (name + '.brs')
        target.write_text(program, encoding='utf-8')
        result.append({'name': name, 'git_ref': ref, 'source_path': path,
                       'source_sha256': sha(raw), 'program_sha256': sha(target.read_bytes()),
                       'expected': oracle, 'execution': 'not_run'})
    return result


def execute(brs, dest, manifest):
    version = subprocess.check_output([brs, '--version'], text=True, timeout=10)
    if not re.search(r'(?<!\d)0\.45\.0(?!\d)', version):
        raise ValueError(f'Versión no adjudicada: {version}')
    for item in manifest:
        result = subprocess.run([brs, str(dest / (item['name'] + '.brs'))],
                                capture_output=True, text=True, timeout=30)
        (dest / (item['name'] + '.log')).write_text(result.stdout + result.stderr)
        item['returncode'] = result.returncode
        if result.returncode:
            item['execution'] = 'harness_error_not_behavioral_red'
            continue
        actual = [json.loads(line[1:]) for line in result.stdout.splitlines() if line.startswith('@')]
        item['actual'] = actual
        # RED solo si la observación identifica el defecto, no por un error de ejecución.
        if item['name'] == 'r02-baseline':
            item['execution'] = ('discriminating_red' if actual == [[1, '', 'producer-A', True], [1, 'known', 'producer-A', True]] else 'unexpected')
        elif item['name'] == 'r04-candidate':
            item['execution'] = ('discriminating_red' if actual == [90, 90, 0] else 'pass' if actual == item['expected'] else 'unexpected')
        else:
            item['execution'] = 'pass' if actual == item['expected'] else 'unexpected'


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('destination', type=Path)
    parser.add_argument('--integrated-repo', type=Path)
    parser.add_argument('--integrated-ref')
    parser.add_argument('--brs', help='Ruta de brs 0.45.0 previamente cualificado')
    args = parser.parse_args()
    manifest = prepare(ROOT, args.destination.resolve(), args.integrated_repo, args.integrated_ref)
    if args.brs:
        execute(args.brs, args.destination.resolve(), manifest)
    (args.destination / 'runtime-manifest.json').write_text(json.dumps(manifest, indent=2) + '\n')
    print(json.dumps(manifest, indent=2))
    if args.brs:
        states = [item['execution'] for item in manifest]
        if states[:2] != ['discriminating_red', 'pass'] or states[2] not in ('pass', 'discriminating_red'):
            raise SystemExit(2)
        if states[2] == 'discriminating_red':
            raise SystemExit(1)

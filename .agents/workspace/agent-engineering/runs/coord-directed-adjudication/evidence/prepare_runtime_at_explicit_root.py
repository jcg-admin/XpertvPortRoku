"""Prepara arneses sobre fuentes Git reales; ejecución solo con brs fijado."""
import ast
import hashlib
import json
import re
import subprocess
from pathlib import Path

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


def mock_source(path):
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


def prepare(repo, dest, bridge_runtime, test_contracts, integrated_repo=None, integrated_ref=None):
    if not all(path.is_absolute() and path.resolve() == path for path in (repo, dest, bridge_runtime, test_contracts)):
        raise ValueError('Explicit canonical paths are required')
    ast.parse(test_contracts.read_bytes(), filename=str(test_contracts))
    dest.mkdir(parents=True, exist_ok=True)
    programs = []
    expected = [[0, '', '', True], [1, 'known', 'producer-A', True]]
    for name, ref in [('r02-baseline', BASE), ('r02-candidate', CANDIDATE)]:
        raw = source(repo, ref, PLAYER)
        programs.append((name, ref, PLAYER, raw, routine(raw, 'OnControlChanged') + '\n' + mock_source(bridge_runtime), expected))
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


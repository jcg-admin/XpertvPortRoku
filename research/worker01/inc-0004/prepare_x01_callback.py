"""Genera un arnés de callback real con entregas ordenadas explícitamente."""
import argparse
import hashlib
import json
import re
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
HEAD = '9e32d76fd7450ff9d2c4984c82024a476f03f70f'
INTEGRATED = '4612f3669c70389d9882700cbe1bcce791d219bb'
PLAYER = 'XuperTV Roku vmanguangua fixed/components/5ac93.brs'
TASK = 'XuperTV Roku vmanguangua fixed/components/Tasks/BridgeTask.brs'

# La entrega es una barrera controlada, no una simulación de threads Roku.
SHIM = '''
function SafeStr(value)
    if value = invalid then return ""
    return value
end function
function SameNode(other)
    return m.nodeId = other.nodeId
end function
function EventNode()
    return m.node
end function
function EventData()
    return m.data
end function
sub FlashAV(message)
end sub
sub SetVodPlaybackState(value)
    m.vodPlaybackState = value
end sub
sub PlayUrl(url, headers, live, format)
    m.plays = m.plays + 1
end sub
sub StopPcBridge()
    m.stops = m.stops + 1
end sub
sub ClosePlayerMenu()
end sub
sub StopTsProxy()
end sub
sub StopVodDurTask()
end sub
sub ResetSubContent()
end sub
function NewNode(id, host)
    return {nodeId: id, bridgeHost: host, IsSameNode: SameNode}
end function
function NewEvent(node, payload)
    return {node: node, data: payload, GetRoSGNode: EventNode, GetData: EventData}
end function
function Reply(gen, requestId, epoch, version, sid)
    ' ok es el adaptador de compatibilidad del callback existente.
    ' No se afirma que sea un campo del binding adjudicado.
    return {ok: true, generation: gen, requestId: requestId, serverEpoch: epoch, protocolVersion: version, sid: sid, playUrl: "http://127.0.0.1/synthetic.m3u8", encoder: "synthetic"}
end function
sub InitializeCase()
    m.vodGen = 8
    m.liveGen = 4
    m.bridgeTask = NewNode("current", "https://current.invalid")
    m.bridgeSid = ""
    m.bridgeSessionHost = "https://current.invalid"
    m.bridgeUsed = true
    m.playingBridge = false
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.spinner = {visible: true}
    m.video = {}
    m.top = {}
    m.plays = 0
    m.stops = 0
    m.slbTask = invalid
    m.licTask = invalid
    m.probeTask = invalid
    m.vodFallbackTimer = invalid
    m.proxyTask = invalid
    ' Contexto del caso, no campos productivos existentes.
    m.expectedRequestId = "request-current"
    m.expectedEpoch = "epoch-current"
end sub
sub ObserveCase(name)
    print "@" + FormatJson([name, m.plays, m.stops, m.bridgeSid, m.playingBridge])
end sub
sub Main()
    InitializeCase()
    OnBridgeSessionResult(NewEvent(m.bridgeTask, Reply(8, "request-current", "epoch-current", 1, "sid-current")))
    ObserveCase("valid")
    InitializeCase()
    OnBridgeSessionResult(NewEvent(m.bridgeTask, Reply(8, "request-other", "epoch-current", 1, "sid-other")))
    ObserveCase("wrong-request")
    InitializeCase()
    OnBridgeSessionResult(NewEvent(m.bridgeTask, Reply(8, "request-current", "epoch-old", 1, "sid-other")))
    ObserveCase("wrong-epoch")
    InitializeCase()
    OnBridgeSessionResult(NewEvent(m.bridgeTask, Reply(8, "request-current", "epoch-current", 2, "sid-other")))
    ObserveCase("wrong-version")
    InitializeCase()
    OnBridgeSessionResult(NewEvent(m.bridgeTask, Reply(8, "request-current", "epoch-current", 1, "")))
    ObserveCase("missing-sid")
    InitializeCase()
    OnBridgeSessionResult(NewEvent(NewNode("old", "https://old.invalid"), Reply(8, "request-old", "epoch-old", 1, "sid-old")))
    ObserveCase("old-node")
    InitializeCase()
    OnBridgeSessionResult(NewEvent(m.bridgeTask, Reply(7, "request-old", "epoch-current", 1, "sid-old")))
    ObserveCase("old-generation")
    InitializeCase()
    retired = m.bridgeTask
    delayed = NewEvent(retired, Reply(8, "request-current", "epoch-current", 1, "sid-old"))
    ' Barrera: stop primero, entrega posterior del evento ya capturado.
    OnControlChanged({GetData: StopData})
    OnBridgeSessionResult(delayed)
    ObserveCase("after-stop")
    InitializeCase()
    retired = m.bridgeTask
    delayed = NewEvent(retired, Reply(8, "request-current", "epoch-current", 1, "sid-old"))
    OnControlChanged({GetData: StopData})
    m.bridgeTask = NewNode("successor", "https://new.invalid")
    m.bridgeSessionHost = "https://new.invalid"
    m.bridgeUsed = true
    m.bridgeSid = "sid-successor"
    m.playingBridge = true
    ' Barrera: sucesor publicado antes de entregar respuesta anterior.
    OnBridgeSessionResult(delayed)
    ObserveCase("after-replacement")
end sub
function StopData()
    return "stop"
end function
'''

CASES = {
    'valid': [1, 0, 'sid-current', True],
    'wrong-request': [0, 0, '', False],
    'wrong-epoch': [0, 0, '', False],
    'wrong-version': [0, 0, '', False],
    'missing-sid': [0, 0, '', False],
    'old-node': [0, 0, '', False],
    'old-generation': [0, 0, '', False],
    'after-stop': [0, 0, '', False],
    'after-replacement': [0, 0, 'sid-successor', True],
}
DISCRIMINATING = {'wrong-request', 'wrong-epoch', 'wrong-version',
                  'missing-sid'}


def sha(data):
    return hashlib.sha256(data).hexdigest()


def source(repo, revision, path):
    return subprocess.check_output(['git', '-C', str(repo), 'show',
                                    f'{revision}:{path}'])


def routine(raw, name):
    pattern = rf'(?im)^(?:sub|function) {name}\(.*?^end (?:sub|function)[ \t]*$'
    return re.search(pattern, raw.decode(), re.S | re.M).group()


def prepare(dest, integrated):
    dest.mkdir(parents=True, exist_ok=True)
    raw = source(ROOT, HEAD, PLAYER)
    assert raw == source(integrated, INTEGRATED, PLAYER)
    task = source(ROOT, HEAD, TASK)
    assert task == source(integrated, INTEGRATED, TASK)
    names = ('OnBridgeSessionResult', 'OnControlChanged')
    routines = [routine(raw, name) for name in names]
    program = '\n\n'.join(routines) + '\n' + SHIM
    file = dest / 'x01-callback-current.brs'
    file.write_text(program, encoding='utf-8')
    return {'parent': HEAD, 'integrated': INTEGRATED,
            'source_sha256': sha(raw), 'task_sha256': sha(task),
            'routines': {name: sha(text.encode()) for name, text in
                         zip(names, routines)},
            'program_sha256': sha(file.read_bytes()), 'expected': CASES,
            'scope': 'callback body; synthetic node/event and side effects; '
                     'no transport/auth/cancel/renew execution',
            'execution': 'not_run'}


def classify(stdout, returncode):
    """Rechaza salidas incompletas o errores de arnés como RED."""
    if returncode:
        return {'state': 'harness_error_not_red'}
    try:
        rows = [json.loads(line[1:]) for line in stdout.splitlines()
                if line.startswith('@')]
        if any(not isinstance(row, list) or len(row) != 5 for row in rows):
            raise ValueError('invalid row')
        if [row[0] for row in rows] != list(CASES):
            raise ValueError('missing, duplicate or reordered case')
        actual = {row[0]: row[1:] for row in rows}
    except (ValueError, TypeError, IndexError):
        return {'state': 'invalid_observations_not_red'}
    mismatches = [key for key, value in CASES.items() if actual[key] != value]
    # Un control positivo fallido invalida el RED discriminante.
    if any(key not in DISCRIMINATING for key in mismatches):
        state = 'control_failure_not_red'
    elif mismatches:
        # Solo la adopción del resultado inválido confirma el caso candidato.
        observed = {'wrong-request': [1, 0, 'sid-other', True],
                    'wrong-epoch': [1, 0, 'sid-other', True],
                    'wrong-version': [1, 0, 'sid-other', True],
                    'missing-sid': [1, 0, '', True]}
        state = ('discriminating_red' if all(actual[k] == observed[k]
                 for k in mismatches) else 'unexpected_not_red')
    else:
        state = 'callback_observations_match'
    return {'state': state, 'mismatches': mismatches, 'actual': actual}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('dest', type=Path)
    parser.add_argument('--integrated', required=True, type=Path)
    parser.add_argument('--brs', help='brs 0.45.0 previamente cualificado')
    args = parser.parse_args()
    manifest = prepare(args.dest, args.integrated)
    if not args.brs or not shutil.which(args.brs):
        manifest['execution'] = 'blocked_x02_no_qualified_brs'
        code = 77
    else:
        version = subprocess.check_output([args.brs, '--version'], text=True,
                                          timeout=10)
        if not re.search(r'(?<!\d)0\.45\.0(?!\d)', version):
            manifest['execution'] = 'blocked_x02_wrong_version'
            code = 77
        else:
            result = subprocess.run([args.brs, str(args.dest / 'x01-callback-current.brs')],
                                    capture_output=True, text=True, timeout=30)
            (args.dest / 'callback.log').write_text(result.stdout + result.stderr)
            manifest['observation'] = classify(result.stdout, result.returncode)
            manifest['execution'] = manifest['observation']['state']
            code = {'discriminating_red': 1,
                    'callback_observations_match': 0}.get(manifest['execution'], 2)
    (args.dest / 'manifest.json').write_text(json.dumps(manifest, indent=2) + '\n')
    print(json.dumps(manifest, indent=2))
    return code


if __name__ == '__main__':
    raise SystemExit(main())

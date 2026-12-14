"""Ejecuta fragmentos exactos con dobles, sin red ni registro real."""
import base64
import hashlib
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
REV = 'fca80534b8c85a98a1cda45698944fa412357d67'
APP = 'XuperTV Roku vmanguangua fixed/'


def sha(data):
    return hashlib.sha256(data).hexdigest()


def dump(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n')


def extract(path, name, replacements=()):
    raw = subprocess.check_output(['git', 'show', REV + ':' + APP + path], cwd=ROOT)
    text = raw.decode('utf-8-sig')
    pattern = r'(?im)^(?:function|sub) ' + re.escape(name) + r'\([^\n]*\n.*?^end (?:function|sub)[ \t]*$'
    matches = list(re.finditer(pattern, text, re.S | re.M))
    assert len(matches) == 1, name
    match = matches[0]
    original = match.group()
    code = original
    for a, b in replacements:
        assert a in code, (name, a)
        code = code.replace(a, b)
    return code, dict(path=APP + path, name=name, source_sha256=sha(raw),
                      first=text.count('\n', 0, match.start()) + 1,
                      last=text.count('\n', 0, match.end()) + 1,
                      original_sha256=sha(original.encode()),
                      executed_sha256=sha(code.encode()), substitutions=replacements)


def main():
    a = 'source/a7f19.brs'
    b = 'source/72ab4.brs'
    c = 'components/29bd4.brs'
    d = 'components/Tasks/9c751.brs'
    o = 'components/Tasks/OtaKitTask.brs'
    node = [('CreateObject("roSGNode", "Timer")', 'MockNode("Timer")')]
    specs = [(a, n, []) for n in ['AsInt', 'JsonEsc', 'Api_PortalHosts',
                                 'Api_HostFromUrl', 'Api_BasePathOf', 'Api_BuildPortalUrls', 'Api_ParseOp']]
    specs += [(a, 'Api_OpTask', [('createObject("roSGNode", "XuperTask")', 'MockNode("XuperTask")')])]
    specs += [(b, n, []) for n in ['v4a32', 'v4a26', 'v4a21_activeKv', 'v4a21_resetCache']]
    specs += [(b, 'v4a21_readRawActive', [('ReadAsciiFile(', 'MockRead(')])]
    specs += [(b, 'v4a21_saveOta', [('ReadAsciiFile(', 'MockRead('), ('WriteAsciiFile(', 'MockWrite('), ('CreateObject("roDateTime").AsSeconds().ToStr()', 'MockSeconds().ToStr()')])]
    specs += [(b, 'v4a21', [('function v4a21()', 'function ActualKit()'), ('ReadAsciiFile(', 'MockRead(')])]
    specs += [(c, n, []) for n in ['OnSessionStale', 'RegisterAccount', 'OnRenewSnToken', 'OnRenewActive', 'OnRenewError', 'OnRetryTick', 'TryEnterHome']]
    specs += [(c, 'RenewFailed', node), (c, 'CheckOtaKit', [('CreateObject("roDateTime").AsSeconds()', 'MockSeconds()'), ('CreateObject("roSGNode", "OtaKitTask")', 'MockNode("OtaKitTask")')]), (c, 'OnOtaDone', [('CreateObject("roAppInfo").GetValue("build_version")', '"1"')])]
    specs += [(d, 'XuperTask', [('CreateObject("roUrlTransfer")', 'MockTransfer()'), ('CreateObject("roMessagePort")', 'MockPort()'), ('wait(timeoutMs, port)', 'MockWait(timeoutMs, port)'), ('type(msg) <> "roUrlEvent"', 'MockEventType(msg) <> "roUrlEvent"')])]
    specs += [(o, 'RunOtaCheck', [('CreateObject("roDateTime").AsSeconds().ToStr()', 'MockSeconds().ToStr()')]), (o, 'ParseManifestBuild', [])]
    specs += [('source/d29a3.brs', n, []) for n in ['IsValidStr', 'SafeStr']]
    program, sources = [], []
    for path, name, repl in specs:
        code, provenance = extract(path, name, repl)
        program.append(code)
        sources.append(provenance)
    program.append((HERE / 'fixture.brs.txt').read_text())
    raw = ('\n\n'.join(program).rstrip() + '\n').encode()
    (HERE / 'lab.brs').write_bytes(raw)
    with tempfile.TemporaryDirectory(prefix='portal-evolution-') as tmp:
        proc = subprocess.run([str(Path(sys.argv[1]).resolve()), '--root', tmp, str(HERE / 'lab.brs')], capture_output=True, timeout=60)
    (HERE / 'execution.raw.b64').write_bytes(base64.encodebytes(proc.stdout))
    (HERE / 'execution.err').write_bytes(proc.stderr)
    (HERE / 'execution.exit').write_text(str(proc.returncode) + '\n')
    normalized = b'\n'.join(line.rstrip() for line in proc.stdout.splitlines()) + b'\n'
    (HERE / 'execution.log').write_bytes(normalized)
    proc.check_returncode()
    cases = []
    for line in normalized.decode().splitlines():
        if line.startswith('NETEV|'):
            _, case, value = line.split('|')
            cases.append(dict(id=case, passed=value == 'true'))
    expected = json.loads((HERE / 'expected.json').read_bytes())
    assert [c['id'] for c in cases] == [e['id'] for e in expected], cases
    assert all(c['passed'] for c in cases), cases
    dump(HERE / 'results.json', dict(source_revision=REV, runtime='brs 0.45.0', program_sha256=sha(raw), sources=sources, cases=cases, passed=len(cases), network_calls=0, scope='Rutinas extraídas con dobles de configuración, cifrado, registry, reloj, archivos, nodos y transporte. No SceneGraph, DNS, TLS, backend ni OTA real.'))
    print(f'{len(cases)}/{len(cases)} observaciones verificadas')


if __name__ == '__main__':
    main()

"""Cualifica rutinas Portal extraídas por revisión, sin acceso a servicios."""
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
APP = 'XuperTV Roku vmanguangua fixed/'
REV = 'ecbfdcffce8c2dc768519044351fabb5b9b2e40a'


def digest(data):
    return hashlib.sha256(data).hexdigest()


def get(path):
    raw = subprocess.check_output(['git', '-C', str(ROOT), 'show',
                                   REV + ':' + APP + path])
    return raw.decode('utf-8-sig'), digest(raw)


def routine(text, name):
    pat = r'(?im)^(?:function|sub) ' + re.escape(name) + r'\([^\n]*\n.*?^end (?:function|sub)[ \t]*$'
    rows = list(re.finditer(pat, text, re.S | re.M))
    assert len(rows) == 1, name
    row = rows[0]
    return row.group(), text.count('\n', 0, row.start()) + 1, text.count('\n', 0, row.end()) + 1


def main():
    paths = {
        'source/a7f19.brs': ['Api_PortalHosts', 'Api_HostFromUrl',
                            'Api_BasePathOf', 'Api_BuildPortalUrls',
                            'Api_ParseOp', 'Api_LicenseGone'],
        'source/d29a3.brs': ['IsValidStr', 'SafeStr'],
        'source/72ab4.brs': ['v4a26'],
        'components/Tasks/9c751.brs': ['XuperTask'],
    }
    program = []
    provenance = []
    for path, names in paths.items():
        text, sha = get(path)
        for name in names:
            code, first, last = routine(text, name)
            original = code
            substitutions = []
            if name == 'XuperTask':
                for before, after in [
                    ('CreateObject("roUrlTransfer")', 'MockTransfer()'),
                    ('CreateObject("roMessagePort")', 'MockPort()'),
                    ('wait(timeoutMs, port)', 'MockWait(timeoutMs, port)'),
                    ('type(msg) <> "roUrlEvent"', 'MockEventType(msg) <> "roUrlEvent"'),
                ]:
                    assert code.count(before) == 1
                    code = code.replace(before, after)
                    substitutions.append([before, after])
            program.append(code)
            provenance.append({'path': APP + path, 'file_sha256': sha,
                               'function': name, 'first': first, 'last': last,
                               'original_sha256': digest(original.encode()),
                               'executed_sha256': digest(code.encode()),
                               'substitutions': substitutions})
    program.append((HERE / 'portal-fixture.brs.txt').read_text())
    raw = ('\n\n'.join(program).rstrip() + '\n').encode()
    (HERE / 'portal-lab.brs').write_bytes(raw)
    # No se ejecutan componentes nativos de red, criptografía ni registro.
    with tempfile.TemporaryDirectory(prefix='xpr-portal-') as tmp:
        p = subprocess.run([str(Path(sys.argv[1]).resolve()), '--root', tmp,
                            str(HERE / 'portal-lab.brs')], capture_output=True,
                           timeout=40)
    (HERE / 'portal-execution.raw.b64').write_bytes(base64.encodebytes(p.stdout))
    (HERE / 'portal-execution.err').write_bytes(p.stderr)
    (HERE / 'portal-execution.exit').write_text(str(p.returncode)+'\n')
    normalized = b'\n'.join(line.rstrip() for line in p.stdout.splitlines()) + b'\n'
    (HERE / 'portal-execution.log').write_bytes(normalized)
    p.check_returncode()
    cases = []
    for line in normalized.decode().splitlines():
        if line.startswith('NETCASE|'):
            _, case, state = line.split('|')
            cases.append({'id': case, 'pass': state == 'true'})
    expected = json.loads((HERE / 'portal-expected.json').read_text())
    assert [r['id'] for r in cases] == [r['id'] for r in expected], cases
    assert all(row['pass'] for row in cases), cases
    result = {'source_revision': REV, 'runtime': 'brs 0.45.0',
              'program_sha256': digest(raw), 'routines': provenance,
              'cases': cases, 'passed': len(cases), 'network_calls': 0,
              'scope': 'Source routines with synthetic configuration, event, registry, crypto and transport doubles. Not native SceneGraph, actual TLS, DNS, service authority, session delivery or OTA.'}
    (HERE / 'portal-results.json').write_text(json.dumps(result, indent=2, ensure_ascii=False)+'\n')
    print(f"{len(cases)}/{len(cases)} synthetic observations; no network")


if __name__ == '__main__':
    main()

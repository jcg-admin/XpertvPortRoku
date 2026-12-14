"""Reproduce políticas de sonda e imágenes sin tráfico ni credenciales."""
import base64
import json
import subprocess
import sys
import tempfile
from pathlib import Path

from replay import extract, sha, dump

HERE = Path(__file__).resolve().parent
OUT = HERE / 'dynamic'


def main():
    specs = [('components/17c82.brs', n, []) for n in (
        'UrlHost', 'RewriteUrlHost', 'ExpandPosterFallbacks')]
    specs += [('components/Tasks/CodecProbeTask.brs', 'ProbeOp', [
        ('CreateObject("roMessagePort")', 'MockPort()'),
        ('wait(6500, port)', 'MockWait(6500, port)'),
        ('type(msg) = "roUrlEvent"', 'MockEventType(msg) = "roUrlEvent"')]),
        ('components/Tasks/CodecProbeTask.brs', 'NewHttpReq', [
            ('CreateObject("roUrlTransfer")', 'MockTransfer()')])]
    # Reutiliza el laboratorio previamente persistido sin alterar sus bytes.
    prior = (HERE / 'lab.brs').read_text()
    common = prior[:prior.rindex('sub Main()')]
    parts, sources = [common], []
    for path, name, repl in specs:
        code, ref = extract(path, name, repl)
        parts.append(code)
        sources.append(ref)
    parts.append((OUT / 'fixture.brs.txt').read_text())
    program = ('\n\n'.join(parts).rstrip()+'\n').encode()
    (OUT/'lab.brs').write_bytes(program)
    with tempfile.TemporaryDirectory(prefix='portal-dynamic-') as tmp:
        proc = subprocess.run([str(Path(sys.argv[1]).resolve()), '--root', tmp,
                               str(OUT/'lab.brs')], capture_output=True, timeout=60)
    (OUT/'execution.raw.b64').write_bytes(base64.encodebytes(proc.stdout))
    (OUT/'execution.err').write_bytes(proc.stderr)
    (OUT/'execution.exit').write_text(str(proc.returncode)+'\n')
    log = b'\n'.join(x.rstrip() for x in proc.stdout.splitlines())+b'\n'
    (OUT/'execution.log').write_bytes(log)
    proc.check_returncode()
    cases = [dict(id=x.split('|')[1], passed=x.split('|')[2]=='true')
             for x in log.decode().splitlines() if x.startswith('NETEV|')]
    expected = json.loads((OUT/'expected.json').read_text())
    assert [x['id'] for x in cases] == [x['id'] for x in expected]
    assert all(x['passed'] for x in cases), cases
    dump(OUT/'results.json', dict(prior_lab_sha256=sha(prior.encode()),
                                 program_sha256=sha(program), sources=sources,
                                 cases=cases, passed=len(cases), network_calls=0,
                                 scope='Sonda e imágenes, dobles de red y valores sintéticos; no medios reales.'))
    print(f'{len(cases)}/{len(cases)} observaciones dinámicas')


if __name__ == '__main__':
    main()

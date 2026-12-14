"""Ejecutor dirigido de métodos reales. Los observables no son aún RED/GREEN X01."""
import argparse
import functools
from http.server import BaseHTTPRequestHandler, SimpleHTTPRequestHandler, ThreadingHTTPServer
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import threading

from prepare_directed import generate


def fixture(root):
    inputs = ['-f', 'lavfi', '-i', 'testsrc2=s=160x96:r=24:d=18']
    for hz in (400, 500, 600, 700, 800, 900):
        inputs += ['-f', 'lavfi', '-i', f'sine=f={hz}:d=18']
    maps = ['-map', '0:v:0']
    for i in range(1, 7):
        maps += ['-map', f'{i}:a:0']
    tags = []
    for i, lang in enumerate(('por', 'eng', 'spa', 'und', 'spa', 'fra')):
        tags += [f'-metadata:s:a:{i}', 'language=' + lang]
    tags += ['-metadata:s:a:2', 'title=Latino']
    subprocess.run(['ffmpeg', '-v', 'error', '-y', *inputs, *maps,
                    '-c:v', 'libx264', '-threads', '2', '-g', '48',
                    '-c:a', 'aac', *tags, str(root/'fixture.mkv')],
                   check=True, timeout=60)
    info = json.loads(subprocess.check_output(['ffprobe', '-v', 'error',
        '-show_streams', '-of', 'json', str(root/'fixture.mkv')], timeout=20))
    audio = [s for s in info['streams'] if s['codec_type'] == 'audio']
    assert len(audio) == 6
    assert [s.get('tags', {}).get('language', 'und') for s in audio] == ['por','eng','spa','und','spa','fra']
    assert audio[2]['tags']['title'] == 'Latino'
    return {'audio_count':len(audio), 'tags':[s.get('tags', {}) for s in audio],
            'boundary':'fixture only, not ProbeAudioTracks execution'}


class InstallerServer(BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'
    def do_POST(self):
        if self.path != '/plugin_install':
            self.send_error(404)
            return
        body = self.rfile.read(int(self.headers['Content-Length']))
        assert b'synthetic.zip' in body
        code, truncated = self.server.disposition
        response = b'fixture-response'
        self.send_response(code)
        self.send_header('Content-Length', str(len(response) + (40 if truncated else 0)))
        self.send_header('Connection', 'close')
        self.end_headers()
        self.wfile.write(response)
        self.wfile.flush()
        self.close_connection = True

    def log_message(self, *_):
        pass


def run(args):
    if args.fixture_only:
        with tempfile.TemporaryDirectory() as temp:
            print(json.dumps(fixture(Path(temp)), indent=2))
        return 0
    executable = shutil.which('dotnet')
    if not executable:
        print('BLOCKED_X02: dotnet ausente; no compilación ni ejecución C#')
        return 77
    sdk = Path(executable).resolve()
    compiler = sdk.parent/'sdk/8.0.428/Roslyn/bincore/csc.dll'
    refs = sorted((sdk.parent/'packs/Microsoft.NETCore.App.Ref').glob('8.*/ref/net8.0/*.dll'))
    if not compiler.is_file() or not refs or not shutil.which('ffmpeg'):
        print('BLOCKED_X02: SDK fijado, referencias o FFmpeg ausentes')
        return 77
    with tempfile.TemporaryDirectory() as temp:
        root = Path(temp)
        env = dict(os.environ, TMPDIR=temp, DOTNET_CLI_TELEMETRY_OPTOUT='1',
                   NO_PROXY='127.0.0.1,localhost', no_proxy='127.0.0.1,localhost')
        generate(root)
        for name in ('BridgeDirected','InstallerDirected'):
            (root/(name+'.runtimeconfig.json')).write_text(json.dumps({'runtimeOptions':{
                'tfm':'net8.0','framework':{'name':'Microsoft.NETCore.App','version':'8.0.0'}}}))
            try:
                subprocess.run([sdk, compiler, '-nologo', '-out:'+name+'.dll',
                    *['-r:'+str(p) for p in refs], name+'.cs'], cwd=root,
                    env=env, check=True, timeout=60)
            except (subprocess.CalledProcessError, subprocess.TimeoutExpired):
                print('INCONCLUSIVE_COMPILATION', name)
                return 2
        try:
            print(json.dumps(fixture(root)))
        except (AssertionError, subprocess.SubprocessError):
            print('INCONCLUSIVE_FIXTURE')
            return 3
        handler = functools.partial(SimpleHTTPRequestHandler, directory=root)
        server = ThreadingHTTPServer(('127.0.0.1',0), handler)
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            url = f'http://127.0.0.1:{server.server_port}/fixture.mkv'
            result = subprocess.run([sdk,'BridgeDirected.dll',url,str(root/'sessions'),url],
                                    cwd=root,env=env, text=True,capture_output=True,timeout=180)
            print(result.stdout, end=''); print(result.stderr, end='')
        finally:
            server.shutdown(); server.server_close(); thread.join(3)
        bridge_ok = result.returncode == 0 and all('PASS '+case in result.stdout for case in
            ('BR-DICT','BR-AUDIO','BR-PROBE','BR-SID','BR-CANCEL-ABSENT'))
        if not bridge_ok:
            print('INCONCLUSIVE_OR_CONTRACT_FAILURE: review bridge evidence; not X01 RED')
        installer_ok = True
        for code, truncated in ((200,False),(503,False),(503,True)):
            server = ThreadingHTTPServer(('127.0.0.1',0),InstallerServer)
            server.disposition = code,truncated
            thread = threading.Thread(target=server.serve_forever,daemon=True);thread.start()
            try:
                outcome = subprocess.run([sdk,'InstallerDirected.dll',f'127.0.0.1:{server.server_port}'],
                    cwd=root,env=env,text=True,capture_output=True,timeout=60)
                print(f'CASE INSTALL-{code}-{truncated}',outcome.stdout,outcome.stderr)
                normal = f'OBS INSTALL status={code} ' in outcome.stdout and ' body=' in outcome.stdout
                # 503 truncado: caracterizar excepción/resultado, nunca inferir
                # disposición de HttpWebResponse por el cierre del socket.
                observed = ('OBS INSTALL exception=' in outcome.stdout or normal) if truncated else normal
                installer_ok &= outcome.returncode == 0 and observed
            finally:
                server.shutdown();server.server_close();thread.join(3)
        return 0 if bridge_ok and installer_ok else 4


if __name__ == '__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--fixture-only',action='store_true')
    raise SystemExit(run(parser.parse_args()))

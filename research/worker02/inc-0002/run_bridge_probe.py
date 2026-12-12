"""Ejecuta el RED de fuente C# con SDK fijado y medio propio por HTTP local."""
import functools
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import threading

from prepare_bridge_probe import generate


def main():
    executable = shutil.which('dotnet')
    if not executable:
        print('BLOCKED: dotnet no disponible; no compilación ni ejecución C#')
        return 77
    sdk = Path(executable).resolve()
    compiler = sdk.parent / 'sdk/8.0.428/Roslyn/bincore/csc.dll'
    refs = sorted((sdk.parent/'packs/Microsoft.NETCore.App.Ref').glob('8.*/ref/net8.0/*.dll'))
    if not compiler.is_file() or not refs or not shutil.which('ffmpeg'):
        print('BLOCKED: SDK 8.0.428, referencias o FFmpeg no disponibles')
        return 77
    with tempfile.TemporaryDirectory() as directory:
        root = Path(directory)
        (root/'BridgeProbe.cs').write_text(generate()[0])
        (root/'BridgeProbe.runtimeconfig.json').write_text(json.dumps({'runtimeOptions':{
            'tfm':'net8.0','framework':{'name':'Microsoft.NETCore.App','version':'8.0.0'}}}))
        env = dict(os.environ, TMPDIR=directory, DOTNET_CLI_TELEMETRY_OPTOUT='1')
        subprocess.run([sdk, compiler, '-nologo', '-out:BridgeProbe.dll',
                        *['-r:'+str(p) for p in refs], 'BridgeProbe.cs'],
                       cwd=root, env=env, check=True, timeout=45)
        subprocess.run(['ffmpeg','-v','error','-f','lavfi','-i','testsrc2=s=160x96:r=24:d=12',
                        '-f','lavfi','-i','sine=f=440:d=12','-c:v','libx264','-g','48',
                        '-c:a','aac','-f','mpegts','fixture.ts'], cwd=root, check=True, timeout=40)
        handler = functools.partial(SimpleHTTPRequestHandler, directory=directory)
        server = ThreadingHTTPServer(('127.0.0.1',0),handler)
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            result = subprocess.run([sdk,'BridgeProbe.dll',f'http://127.0.0.1:{server.server_port}/fixture.ts',
                                     str(root/'sessions')], cwd=root, env=env, text=True,
                                    capture_output=True, timeout=45)
            print(result.stdout, end=''); print(result.stderr, end='', file=sys.stderr)
            if result.returncode and 'RED_X01:' in result.stderr and 'orphan=True' in result.stdout:
                print('RED discriminante observado; no es GREEN.')
                return 1
            if result.returncode:
                print('INCONCLUSIVE: error de arnés/medio, no RED X01 demostrado')
                return 2
            print('Control sin huérfano observado: investigar antes de declarar equivalencia.')
            return 0
        finally:
            server.shutdown();server.server_close();thread.join(3)


if __name__ == '__main__': sys.exit(main())

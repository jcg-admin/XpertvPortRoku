"""Ejecuta el consumidor generado sólo con runtime y ensamblado ya admitidos."""
import argparse
import hashlib
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path
import subprocess
import tempfile
import threading
from package_contract import fixtures


def sha(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def run_case(dotnet, assembly, name, data, accepted, stale):
    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            route = self.path.split('?')[0]
            body = b'build_version=50\n' if route == '/manifest' else data
            if route not in ('/manifest', '/package'):
                self.send_error(404); return
            self.send_response(200)
            self.send_header('Content-Length', str(len(body)))
            self.end_headers(); self.wfile.write(body)
            self.server.requests.append(route)
        def log_message(self, *args): pass
    server = ThreadingHTTPServer(('127.0.0.1', 0), Handler)
    server.requests = []
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    try:
        with tempfile.TemporaryDirectory() as tmp:
            result = subprocess.run([str(dotnet), str(assembly),
                f'http://127.0.0.1:{server.server_port}', tmp,
                'accept' if accepted else 'reject', 'stale' if stale else 'current'],
                text=True, capture_output=True, timeout=45)
            if server.requests != ['/manifest', '/package']:
                state = 'inconclusive_fixture_or_transport'
            elif result.returncode == 0 and 'PASS UPDATE' in result.stdout:
                state = 'pass'
            elif 'CONTRACT ' in result.stderr or 'CONTRACT ' in result.stdout:
                state = 'contract_failure'
            else:
                state = 'inconclusive_runtime_or_harness'
            return dict(case=name, stale=stale, expected=accepted and not stale,
                        exit=result.returncode, stdout=result.stdout,
                        stderr=result.stderr, requests=server.requests, state=state)
    finally:
        server.shutdown(); server.server_close(); thread.join(3)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dotnet', type=Path)
    parser.add_argument('--assembly', type=Path)
    parser.add_argument('--dotnet-sha256')
    parser.add_argument('--assembly-sha256')
    parser.add_argument('--qualified-profile', help='Identidad externa de perfil aprobado')
    args = parser.parse_args()
    # No descubrimiento/activación implícita, ni equivalencia con autorización.
    if not all(vars(args).values()):
        print('BLOCKED_X02: require externally qualified runtime and compiled probe')
        return 77
    for path, expected in [(args.dotnet,args.dotnet_sha256),
                           (args.assembly,args.assembly_sha256)]:
        if not path.is_absolute() or not path.is_file() or sha(path) != expected:
            print('BLOCKED_IDENTITY: path or digest mismatch'); return 77
    results = []
    for name, (data, accepted) in fixtures().items():
        results.append(run_case(args.dotnet,args.assembly,name,data,accepted,False))
    data, accepted = fixtures()['valid']
    results.append(run_case(args.dotnet,args.assembly,'valid-stale',data,accepted,True))
    print(json.dumps({'profile':args.qualified_profile,'cases':results},indent=2))
    return 0 if all(r['state']=='pass' for r in results) else 4


if __name__ == '__main__':
    raise SystemExit(main())

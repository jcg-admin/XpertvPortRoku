"""Cualificación de estímulos y publicación HLS independiente de C#."""
import hashlib
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import http.client
import re
import subprocess
import tempfile
import threading
import time
from pathlib import Path
import unittest
from package_contract import fixtures, accept, materialize
from prepare_update import generate


class Contracts(unittest.TestCase):
    def test_fixture_determinism_and_oracle(self):
        self.assertEqual(fixtures(), fixtures())
        with tempfile.TemporaryDirectory() as tmp:
            cases = materialize(Path(tmp))
        self.assertEqual(len(cases), 10)
        self.assertEqual(sum(c['independent_oracle'] for c in cases), 1)
        self.assertTrue(all(c['literal_predicate'] for c in cases))

    def test_update_loopback_payloads(self):
        # Verifica el fixture HTTP; no simula ni ejecuta el consumidor Installer.
        all_cases = fixtures()
        class Handler(BaseHTTPRequestHandler):
            def do_GET(self):
                name = self.path.split('?')[0]
                if name == '/manifest':
                    data = b'build_version=50\n'
                elif name.startswith('/package/') and name[9:] in all_cases:
                    data = all_cases[name[9:]][0]
                else:
                    self.send_error(404); return
                self.send_response(200)
                self.send_header('Content-Length', str(len(data)))
                self.end_headers(); self.wfile.write(data)
            def log_message(self, *args): pass
        server = ThreadingHTTPServer(('127.0.0.1', 0), Handler)
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            for name, (payload, expected) in all_cases.items():
                conn = http.client.HTTPConnection('127.0.0.1', server.server_port, timeout=5)
                try:
                    conn.request('GET', '/package/' + name + '?_t=1')
                    response = conn.getresponse()
                    self.assertEqual(response.status, 200)
                    received = response.read()
                    self.assertEqual(received, payload)
                    self.assertEqual(accept(received), expected)
                finally: conn.close()
        finally:
            server.shutdown(); server.server_close(); thread.join(3)

    def test_generation_is_reproducible(self):
        with tempfile.TemporaryDirectory() as a, tempfile.TemporaryDirectory() as b:
            left, right = generate(Path(a)), generate(Path(b))
            self.assertEqual(left, right)
            for path in Path(a).glob('*.cs'):
                self.assertEqual(path.read_bytes(), (Path(b)/path.name).read_bytes())
            text = (Path(a)/'InstallerUpdateDirected.cs').read_text()
            self.assertIn('if (request == packageEpoch) apply();', text)
            self.assertIn('RetireDownload();', text)
            self.assertIn('RunWorker(() =>', text)
            self.assertNotIn('raw.githubusercontent.com', text)

    def test_hls_live_publication(self):
        # Hipótesis distinta de retención final: observar playlist mientras produce.
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp); playlist = root/'index.m3u8'
            command = ['ffmpeg','-nostdin','-v','error','-y','-re','-f','lavfi','-i',
                       'testsrc2=s=96x64:r=24:d=6','-f','lavfi','-i','sine=f=440:d=6',
                       '-c:v','libx264','-threads','1','-g','48','-c:a','aac','-ac','2',
                       '-f','hls','-hls_time','2','-hls_list_size','0','-hls_playlist_type','event',
                       '-hls_segment_filename',str(root/'seg_%05d.ts'),str(playlist)]
            child = subprocess.Popen(command, stderr=subprocess.PIPE)
            live = {}; snapshots = 0; deadline = time.monotonic()+20
            try:
                while child.poll() is None:
                    self.assertLess(time.monotonic(), deadline, 'fixture timeout')
                    if playlist.exists():
                        text = playlist.read_text()
                        names = re.findall(r'^seg_\d+\.ts$',text,re.M)
                        if names:
                            snapshots += 1
                            for name in names:
                                path = root/name
                                self.assertTrue(path.is_file(),name)
                                data = path.read_bytes()
                                self.assertGreater(len(data),2048)
                                sha = hashlib.sha256(data).hexdigest()
                                if name not in live:
                                    subprocess.run(['ffprobe','-v','error','-show_entries',
                                        'format=duration','-of','csv=p=0',str(path)],check=True,
                                        timeout=10,stdout=subprocess.DEVNULL)
                                self.assertEqual(live.setdefault(name,sha),sha)
                    time.sleep(.06)
                self.assertEqual(child.returncode,0,child.stderr.read().decode())
                self.assertGreater(snapshots,0)
                self.assertGreater(len(live),0)
                for name, sha in live.items():
                    self.assertEqual(hashlib.sha256((root/name).read_bytes()).hexdigest(),sha)
                self.assertIn('#EXT-X-ENDLIST',playlist.read_text())
                print('LIVE', 'snapshots>=1', 'live_segments', len(live), 'unchanged after completion')
            finally:
                if child.poll() is None: child.kill()
                child.wait(timeout=5); child.stderr.close()


if __name__ == '__main__':
    unittest.main(verbosity=2)

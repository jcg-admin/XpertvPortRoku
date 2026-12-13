"""Pruebas de FFmpeg y fixtures HTTP locales, no de consumidores C#."""
import hashlib
import http.client
import io
import json
from pathlib import Path
import subprocess
import tempfile
import threading
import unittest
import zipfile
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


def run(*args):
    return subprocess.check_output(args, stderr=subprocess.STDOUT, timeout=60)


def ff(*args):
    return run('ffmpeg', '-nostdin', '-v', 'error', '-y', *map(str, args))


def audio(path):
    info = json.loads(run('ffprobe', '-v', 'error', '-show_streams',
                          '-of', 'json', str(path)))
    return [s for s in info['streams'] if s['codec_type'] == 'audio']


class IndependentGaps(unittest.TestCase):
    def test_mixed_channel_mapping(self):
        # Mezcla mono, estéreo y 5.1, con pistas en orden diferente.
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            src, out = root/'mixed.mkv', root/'mixed.ts'
            ff('-f','lavfi','-i','testsrc2=s=64x64:r=10:d=1',
               '-f','lavfi','-i','sine=f=440:d=1',
               '-f','lavfi','-i','aevalsrc=0.1*sin(2*PI*550*t)|0.1*sin(2*PI*660*t):s=48000:d=1:c=stereo',
               '-f','lavfi','-i','aevalsrc=0.1*sin(2*PI*770*t)|0.1*sin(2*PI*770*t)|0.1*sin(2*PI*770*t)|0|0.1*sin(2*PI*770*t)|0.1*sin(2*PI*770*t):s=48000:d=1:c=5.1',
               '-map','0:v','-map','1:a','-map','2:a','-map','3:a',
               '-c:v','libx264','-threads','1','-c:a','pcm_s16le',
               '-metadata:s:a:0','language=eng','-metadata:s:a:1','language=spa',
               '-metadata:s:a:2','language=fra',src)
            self.assertEqual([s['channels'] for s in audio(src)], [1,2,6])
            ff('-i',src,'-map','0:v:0','-map','0:a:1?','-map','0:a:2?',
               '-map','0:a:0?','-c:v','copy','-c:a','aac','-ac','2','-b:a','192k',
               '-metadata:s:a:0','language=spa','-metadata:s:a:1','language=fra',
               '-metadata:s:a:2','language=eng','-disposition:a:0','default',
               '-disposition:a:1','0','-disposition:a:2','0',out)
            tracks = audio(out)
            self.assertEqual([s['channels'] for s in tracks], [2,2,2])
            self.assertEqual([s['tags']['language'] for s in tracks], ['spa','fra','eng'])
            # La señal, y no sólo sus metadatos, identifica la pista.
            import array, math
            peaks = []
            for i in range(3):
                raw = run('ffmpeg','-v','error','-i',str(out),'-map',f'0:a:{i}',
                          '-ac','1','-ar','8000','-f','s16le','-')
                values = array.array('h', raw)[800:4000]
                def power(hz):
                    return sum(v*math.cos(2*math.pi*hz*j/8000) for j,v in enumerate(values))**2 + sum(v*math.sin(2*math.pi*hz*j/8000) for j,v in enumerate(values))**2
                peaks.append(max((440,550,660,770),key=power))
            self.assertIn(peaks[0], (550,660))
            self.assertEqual(peaks[1:], [770,440])
            print('MIXED', [s['channels'] for s in tracks], peaks, flush=True)

    def test_fallback_33_audio_tracks(self):
        # El fallback de AudioMap para >32 no debe truncar el mapa explícito.
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            src, out = root/'many.mkv', root/'many.ts'
            ff('-f','lavfi','-i','sine=f=523:d=0.4',
               *(['-map','0:a']*33), '-c:a','pcm_s16le',src)
            self.assertEqual(len(audio(src)),33)
            ff('-i',src,'-map','0:a?','-c:a','aac','-ac','2','-b:a','192k',out)
            tracks = audio(out)
            self.assertEqual(len(tracks),33)
            self.assertEqual(len({s['id'] for s in tracks}),33)
            print('FALLBACK',len(tracks),'distinct PID',flush=True)

    def test_no_audio_optional_map(self):
        with tempfile.TemporaryDirectory() as tmp:
            src, out = Path(tmp)/'silent.mkv', Path(tmp)/'silent.ts'
            ff('-f','lavfi','-i','testsrc2=s=64x64:r=10:d=0.6',
               '-c:v','libx264','-threads','1',src)
            ff('-i',src,'-map','0:v:0','-map','0:a?','-c:v','copy',
               '-c:a','aac','-ac','2',out)
            self.assertEqual(audio(out),[])

    def test_retire_only_owned_process_and_directory(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            paths = [root/'generation-a',root/'generation-b']
            for p in paths: p.mkdir()
            children = []
            try:
                for p in paths:
                    children.append(subprocess.Popen(['ffmpeg','-nostdin','-v','error','-re','-f','lavfi','-i','sine=f=440','-f','wav',str(p/'active.wav')],stderr=subprocess.DEVNULL))
                import time
                deadline = time.monotonic()+5
                while not all((p/'active.wav').exists() for p in paths):
                    self.assertLess(time.monotonic(),deadline)
                    time.sleep(.02)
                children[0].terminate(); children[0].wait(timeout=5)
                (paths[0]/'active.wav').unlink(); paths[0].rmdir()
                self.assertIsNone(children[1].poll())
                self.assertTrue((paths[1]/'active.wav').exists())
                self.assertFalse(paths[0].exists())
            finally:
                for child in children:
                    if child.poll() is None: child.kill()
                    child.wait(timeout=5)

    def test_zip_prefix_is_not_integrity(self):
        # Reproduce únicamente el predicado literal de CheckGitHubUpdate.
        buf = io.BytesIO()
        with zipfile.ZipFile(buf,'w',zipfile.ZIP_STORED) as z:
            z.writestr('manifest','build_version=50\n')
            z.writestr('synthetic.bin',b'x'*110000)
        valid = buf.getvalue(); truncated = valid[:-22]
        for data in (valid,truncated):
            self.assertTrue(len(data)>100000 and data[:2]==b'PK')
        self.assertTrue(zipfile.is_zipfile(io.BytesIO(valid)))
        self.assertFalse(zipfile.is_zipfile(io.BytesIO(truncated)))
        print('ZIP',len(valid),len(truncated),'both prefix predicate true',flush=True)

    def test_http_out_of_order_fixture(self):
        # Garantiza el estímulo controlado para el futuro consumidor real.
        admitted, release = threading.Event(), threading.Event()
        arrivals = []
        class Handler(BaseHTTPRequestHandler):
            def do_GET(self):
                if self.path == '/old':
                    admitted.set()
                    if not release.wait(5): return
                data = b'build_version=50\n' if self.path == '/old' else b'build_version=51\n'
                self.send_response(200); self.send_header('Content-Length',str(len(data)))
                self.end_headers(); self.wfile.write(data)
            def log_message(self,*args): pass
        server = ThreadingHTTPServer(('127.0.0.1',0),Handler)
        thread = threading.Thread(target=server.serve_forever,daemon=True); thread.start()
        def get(path):
            conn = http.client.HTTPConnection('127.0.0.1',server.server_port,timeout=6)
            try:
                conn.request('GET',path); r=conn.getresponse(); arrivals.append((path,r.status,r.read()))
            finally: conn.close()
        old = threading.Thread(target=get,args=('/old',)); old.start()
        try:
            self.assertTrue(admitted.wait(5)); get('/new'); release.set(); old.join(6)
            self.assertEqual(arrivals,[('/new',200,b'build_version=51\n'),('/old',200,b'build_version=50\n')])
        finally:
            release.set(); old.join(6); server.shutdown(); server.server_close(); thread.join(3)


if __name__ == '__main__':
    unittest.main(verbosity=2)

"""Captura ventanas de productores HLS activos y una entrega HTTP tardía."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.request import urlopen


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def snapshot(directory, dest, sequence, process):
    # La lista publicada por FFmpeg se sustituye atómicamente.
    until = time.monotonic() + 12
    while time.monotonic() < until:
        assert process.poll() is None, 'El productor no está activo'
        playlist = directory / 'index.m3u8'
        if playlist.is_file():
            raw = playlist.read_bytes()
            match = re.search(rb'#EXT-X-MEDIA-SEQUENCE:(\d+)', raw)
            if match and int(match[1]) == sequence:
                names = re.findall(rb'^s\d+\.ts$', raw, re.M)
                if len(names) == 2:
                    dest.mkdir()
                    (dest / 'index.m3u8').write_bytes(raw)
                    for name in names:
                        shutil.copyfile(directory / name.decode(),
                                        dest / name.decode())
                    assert process.poll() is None
                    assert b'#EXT-X-ENDLIST' not in raw
                    return
        time.sleep(.015)
    raise RuntimeError(f'No se observó la ventana {sequence}')


def generate(dest):
    dest.mkdir(parents=True, exist_ok=False)
    with tempfile.TemporaryDirectory() as scratch:
        root = Path(scratch)
        for label, video, sequences in [
            ('a', 'testsrc2=size=160x120:rate=10', [92]),
            ('b', 'color=c=blue:size=160x120:rate=10', [90, 92]),
        ]:
            work = root / label
            work.mkdir()
            cmd = ['ffmpeg', '-hide_banner', '-loglevel', 'error',
                   '-readrate', '4', '-f', 'lavfi', '-i', video,
                   '-an', '-c:v', 'mpeg2video', '-bf', '0', '-g', '10',
                   '-threads', '1', '-f', 'hls', '-hls_time', '1',
                   '-hls_list_size', '2', '-start_number', '90',
                   '-hls_flags', 'omit_endlist+temp_file',
                   '-hls_segment_filename', 's%03d.ts', 'index.m3u8']
            with (work / 'stderr.log').open('wb') as log:
                process = subprocess.Popen(cmd, cwd=work, stderr=log,
                                           stdout=subprocess.DEVNULL)
                try:
                    for seq in sequences:
                        snapshot(work, dest / f'{label}{seq}', seq, process)
                finally:
                    process.terminate()
                    try:
                        process.wait(timeout=5)
                    except subprocess.TimeoutExpired:
                        process.kill()
                        process.wait()
    manifest = {p.relative_to(dest).as_posix(): sha(p.read_bytes())
                for p in sorted(dest.rglob('*')) if p.is_file()}
    (dest / 'manifest.json').write_text(json.dumps(manifest, indent=2) + '\n')


def observe(dest):
    expected = json.loads((dest / 'manifest.json').read_text())
    actual = {p.relative_to(dest).as_posix(): sha(p.read_bytes())
              for p in sorted(dest.rglob('*')) if p.is_file()
              and p.name != 'manifest.json'}
    assert expected == actual
    old = (dest / 'a92/index.m3u8').read_bytes()
    fresh = (dest / 'b90/index.m3u8').read_bytes()
    repeated = (dest / 'b92/index.m3u8').read_bytes()
    assert old != fresh
    assert old == repeated
    old_segment = (dest / 'a92/s092.ts').read_bytes()
    new_segment = (dest / 'b92/s092.ts').read_bytes()
    assert old_segment != new_segment
    captured = threading.Event()
    release = threading.Event()
    state = {'window': old, 'first': True}
    responses = {}

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            assert self.path == '/index.m3u8'
            raw = state['window']
            if state['first']:
                state['first'] = False
                captured.set()
                assert release.wait(5)
            self.send_response(200)
            self.send_header('Content-Length', str(len(raw)))
            self.end_headers()
            self.wfile.write(raw)

        def log_message(self, *args):
            pass

    with ThreadingHTTPServer(('127.0.0.1', 0), Handler) as server:
        listener = threading.Thread(target=server.serve_forever, daemon=True)
        listener.start()
        url = f'http://127.0.0.1:{server.server_port}/index.m3u8'

        def get(key):
            with urlopen(url, timeout=6) as response:
                responses[key] = (response.status, response.read())

        late = threading.Thread(target=get, args=('late',))
        late.start()
        try:
            assert captured.wait(5)
            state['window'] = fresh
            get('new')
            release.set()
            late.join(6)
            assert not late.is_alive()
        finally:
            release.set()
            server.shutdown()
            listener.join()
        assert responses == {'new': (200, fresh), 'late': (200, old)}
    return {'windows': ['a92', 'b90', 'b92'], 'originals_verified': len(actual),
            'same_playlist_at_equal_sequence': old == repeated,
            'same_segment_uri_different_bytes': True,
            'segment_sha256': [sha(old_segment), sha(new_segment)],
            'http_delivery_order': ['b90', 'a92'],
            'http_status': [200, 200], 'producer_sequence_reset': [92, 90],
            'response_hashes': [sha(fresh), sha(old)],
            'limit': 'FFmpeg live windows and actual delayed fixture HTTP; no ManifestProxy or Roku execution'}


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('mode', choices=['generate', 'observe'])
    parser.add_argument('directory', type=Path)
    args = parser.parse_args()
    if args.mode == 'generate':
        generate(args.directory)
    else:
        print(json.dumps(observe(args.directory), indent=2))

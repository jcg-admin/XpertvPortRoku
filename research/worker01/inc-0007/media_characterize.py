"""Caracteriza medios propios con FFmpeg; no ejecuta código Roku."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.request import Request, urlopen

LANGUAGES = 'eng spa por fra deu ita jpn spa kor zho rus ara pol nld swe dan fin nor ces hun'.split()


def sha(data):
    return hashlib.sha256(data).hexdigest()


def execute(args, cwd):
    result = subprocess.run(args, cwd=cwd, capture_output=True, timeout=45,
                            check=True)
    return result.stdout


def ffmpeg(dest, *args):
    execute(['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y', *args],
            dest)


def probe(dest, name, *args):
    return json.loads(execute(['ffprobe', '-v', 'error', *args,
                               '-of', 'json', name], dest))


def packets(raw):
    assert len(raw) % 188 == 0
    for offset in range(0, len(raw), 188):
        p = raw[offset:offset + 188]
        assert p[0] == 0x47
        yield offset, p, ((p[1] & 31) << 8) | p[2]


def crc32_mpeg(section):
    value = 0xffffffff
    for byte in section:
        value ^= byte << 24
        for _ in range(8):
            value = ((value << 1) ^ (0x04c11db7 if value >> 31 else 0)) & 0xffffffff
    return value


def generate(dest):
    # Persistir los originales antes de aplicar cualquier comprobación.
    dest.mkdir(parents=True, exist_ok=False)
    ffmpeg(dest, '-f', 'lavfi', '-i',
           'testsrc2=size=320x240:rate=25:duration=4', '-an', '-c:v',
           'mpeg2video', '-bf', '0', '-g', '12', '-q:v', '3', '-threads',
           '1', '-muxdelay', '0', '-muxpreload', '0', '-f', 'mpegts', 'a.ts')
    ffmpeg(dest, '-i', 'a.ts', '-map', '0:v:0', '-c', 'copy',
           '-output_ts_offset', '90', '-muxdelay', '0', '-muxpreload', '0',
           '-mpegts_flags', 'initial_discontinuity', '-f', 'mpegts', 'b.ts')
    (dest / 'gap.ts').write_bytes((dest / 'a.ts').read_bytes() +
                                  (dest / 'b.ts').read_bytes())
    for name in ['run1', 'run2']:
        (dest / name).mkdir()
        ffmpeg(dest / name, '-i', '../a.ts', '-map', '0:v:0', '-c', 'copy',
               '-f', 'hls', '-hls_time', '1', '-hls_list_size', '2',
               '-start_number', '90', '-hls_segment_filename', 's%03d.ts',
               'index.m3u8')
    args = ['-f', 'lavfi', '-i', 'sine=440:d=0.25']
    for i, lang in enumerate(LANGUAGES):
        args.extend(['-map', '0:a:0', f'-metadata:s:a:{i}', f'language={lang}'])
    ffmpeg(dest, *args, '-c:a', 'aac', '-b:a', '32k', '-f', 'mpegts',
           'wide-pmt.ts')
    manifest = {p.relative_to(dest).as_posix(): sha(p.read_bytes())
                for p in sorted(dest.rglob('*')) if p.is_file()}
    (dest / 'originals.json').write_text(json.dumps(manifest, indent=2) + '\n')


def verify_hls(dest):
    first = {p.name: sha(p.read_bytes()) for p in (dest / 'run1').iterdir()}
    second = {p.name: sha(p.read_bytes()) for p in (dest / 'run2').iterdir()}
    assert first == second and len(first) == 5
    playlist = (dest / 'run1/index.m3u8').read_text()
    assert '#EXT-X-MEDIA-SEQUENCE:92' in playlist
    assert '#EXT-X-ENDLIST' in playlist
    return {'separate_ffmpeg_invocations': 2, 'files_equal': len(first),
            'hashes': dict(sorted(first.items())), 'playlist': playlist,
            'limit': 'finite HLS output; no live restart or Roku execution'}


def fetch_ranges(raw):
    # Servidor de fixture inmutable, no implementación del Bridge.
    etag = '"' + sha(raw) + '"'
    ranges = [(0, 65535), (len(raw) - 131072, len(raw) - 1)]

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            value = self.headers.get('Range')
            if self.path != '/sample.ts' or value not in {
                    f'bytes={lo}-{hi}' for lo, hi in ranges}:
                self.send_error(400)
                return
            lo, hi = map(int, value[6:].split('-'))
            body = raw[lo:hi + 1]
            self.send_response(206)
            self.send_header('ETag', etag)
            self.send_header('Content-Range', f'bytes {lo}-{hi}/{len(raw)}')
            self.send_header('Content-Length', str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *args):
            pass

    server = ThreadingHTTPServer(('127.0.0.1', 0), Handler)
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    samples = []
    metadata = []
    try:
        for lo, hi in ranges:
            url = f'http://127.0.0.1:{server.server_port}/sample.ts'
            request = Request(url, headers={'Range': f'bytes={lo}-{hi}'})
            with urlopen(request, timeout=5) as response:
                data = response.read()
                assert response.status == 206
                assert response.headers['ETag'] == etag
                assert response.headers['Content-Range'] == f'bytes {lo}-{hi}/{len(raw)}'
                assert data == raw[lo:hi + 1]
                samples.append(data)
                metadata.append({'range': [lo, hi], 'status': 206,
                                 'etag': etag, 'bytes': len(data), 'sha256': sha(data)})
    finally:
        server.shutdown()
        server.server_close()
        thread.join(timeout=5)
    return samples, metadata


def pts(dest, name):
    p = probe(dest, name, '-select_streams', 'v:0', '-show_packets',
              '-show_entries', 'packet=pts,pos')['packets']
    return [int(x['pts']) for x in p]


def verify_gap(dest, work):
    raw = (dest / 'gap.ts').read_bytes()
    assert raw == (dest / 'a.ts').read_bytes() + (dest / 'b.ts').read_bytes()
    samples, metadata = fetch_ranges(raw)
    for name, data in zip(['head.ts', 'tail.ts'], samples, strict=True):
        (work / name).write_bytes(data)
    full = pts(dest, 'gap.ts')
    head, tail = pts(work, 'head.ts'), pts(work, 'tail.ts')
    frames = probe(dest, 'gap.ts', '-count_frames', '-select_streams', 'v:0',
                   '-show_entries', 'stream=nb_read_frames,r_frame_rate')['streams'][0]
    assert len(full) == int(frames['nb_read_frames']) == 200
    assert frames['r_frame_rate'] == '25/1'
    jumps = [(i, full[i] - full[i-1]) for i in range(1, len(full))
             if full[i] - full[i-1] != 3600]
    assert len(jumps) == 1 and jumps[0][0] == 100 and jumps[0][1] > 90000
    flags = [o for o, p, pid in packets(raw) if pid == 256 and
             (p[3] >> 4) & 2 and p[4] > 0 and p[5] & 128]
    assert len(flags) == 1 and 65536 <= flags[0] < len(raw) - 131072
    assert head[0] == full[0] and tail[-1] == full[-1]
    apparent = (tail[-1] - head[0]) // 90000
    assert apparent == 93
    return {'ranges': metadata, 'video_pid': 256, 'packets_with_pts': len(full),
            'decoded_frames': int(frames['nb_read_frames']), 'fps': '25/1',
            'coded_frame_seconds': 8, 'first_pts': head[0], 'last_pts': tail[-1],
            'sample_packet_counts': [len(head), len(tail)], 'pts_jumps': jumps,
            'discontinuity_packet_offsets': flags, 'endpoint_delta_floor_seconds': apparent,
            'limit': 'frame count is not wall-clock presentation duration; FFprobe and local HTTP only'}


def verify_pmt(dest):
    raw = (dest / 'wide-pmt.ts').read_bytes()
    program = probe(dest, 'wide-pmt.ts', '-show_programs')['programs'][0]
    tracks = [{'pid': int(s['id'], 16), 'language': s['tags']['language']}
              for s in program['streams']]
    assert [s['language'] for s in tracks] == LANGUAGES
    assert len(tracks) == program['nb_streams'] == 20
    section = bytearray()
    offsets = []
    size = None
    for offset, p, pid in packets(raw):
        if pid != program['pmt_pid']:
            continue
        afc = (p[3] >> 4) & 3
        if afc not in [1, 3]:
            continue
        start = 4 if afc == 1 else 5 + p[4]
        if p[1] & 64:
            if offsets:
                raise AssertionError('PMT incompleta')
            start += 1 + p[start]
            size = 3 + ((p[start+1] & 15) << 8) + p[start+2]
        if size is None:
            continue
        offsets.append(offset)
        section.extend(p[start:])
        if len(section) >= size:
            break
    assert size == 236 and len(offsets) == 2
    assert section[0] == 2 and crc32_mpeg(section[:size]) == 0
    assert [s['pid'] for s in tracks if s['language'] == 'spa'] == [257, 263]
    return {'pmt_pid': program['pmt_pid'], 'section_bytes': size,
            'packet_offsets': offsets, 'crc_valid': True, 'tracks': tracks,
            'limit': 'FFprobe and PSI inspection; no proxy or audio selection executed'}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('originals', type=Path)
    parser.add_argument('work', type=Path)
    parser.add_argument('--generate', action='store_true')
    args = parser.parse_args()
    dest, work = args.originals.resolve(), args.work.resolve()
    if args.generate:
        generate(dest)
    work.mkdir(parents=True, exist_ok=False)
    manifest = json.loads((dest / 'originals.json').read_text())
    actual = {p.relative_to(dest).as_posix(): sha(p.read_bytes())
              for p in sorted(dest.rglob('*'))
              if p.is_file() and p.name != 'originals.json'}
    assert actual == manifest
    result = {'original_files': len(actual), 'R01': verify_hls(dest),
              'R04': verify_gap(dest, work), 'R03_R05': verify_pmt(dest),
              'scope': 'independent media, transport and PSI; no product RED'}
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == '__main__':
    main()

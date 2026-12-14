"""Caracteriza PMT completas y la desaparición de una pista real."""
import argparse
import hashlib
import importlib.util
import json
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
PREVIOUS = HERE.parent / 'inc-0011'
SPEC = importlib.util.spec_from_file_location(
    'media_characterize', HERE.parent / 'inc-0007/media_characterize.py')
MEDIA = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MEDIA)


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def section(packet):
    # Solo secciones PSI completas con inicio y CRC comprobable.
    if not packet[1] & 64:
        return None
    afc = (packet[3] >> 4) & 3
    if afc not in (1, 3):
        return None
    start = 4 if afc == 1 else 5 + packet[4]
    if start >= 188:
        return None
    start += 1 + packet[start]
    if start + 3 > 188:
        return None
    end = start + 3 + ((packet[start + 1] & 15) << 8) + packet[start + 2]
    if end > 188:
        return None
    raw = packet[start:end]
    assert MEDIA.crc32_mpeg(raw) == 0
    return raw


def inspect(path):
    raw = path.read_bytes()
    pmt_pid = None
    records = []
    for offset, packet, pid in MEDIA.packets(raw):
        if pid == 0:
            pat = section(packet)
            if pat is None:
                continue
            assert pat[0] == 0
            programs = [(int.from_bytes(pat[i:i+2], 'big'),
                         int.from_bytes(pat[i+2:i+4], 'big') & 8191)
                        for i in range(8, len(pat)-4, 4)]
            pmt_pid = next(pid for prog, pid in programs if prog != 0)
        elif pid == pmt_pid:
            pmt = section(packet)
            if pmt is None:
                continue
            assert pmt[0] == 2
            cursor = 12 + (int.from_bytes(pmt[10:12], 'big') & 4095)
            tracks = []
            while cursor < len(pmt) - 4:
                end = cursor + 5 + (int.from_bytes(pmt[cursor+3:cursor+5], 'big') & 4095)
                assert end <= len(pmt) - 4
                desc = cursor + 5
                languages = []
                while desc < end:
                    assert desc + 2 <= end
                    stop = desc + 2 + pmt[desc+1]
                    assert stop <= end
                    if pmt[desc] == 10:
                        languages.append(pmt[desc+2:desc+5].decode('ascii'))
                    desc = stop
                tracks.append({'ordinal': len(tracks),
                               'stream_type': pmt[cursor],
                               'pid': int.from_bytes(pmt[cursor+1:cursor+3], 'big') & 8191,
                               'languages': languages})
                cursor = end
            assert cursor == len(pmt) - 4
            records.append({'offset': offset, 'section_bytes': len(pmt),
                            'section_sha256': sha(pmt),
                            'version': (pmt[5] >> 1) & 31,
                            'tracks': tracks, 'crc_valid': True})
    assert records and pmt_pid is not None
    return {'sha256': sha(raw), 'bytes': len(raw), 'pmt_pid': pmt_pid,
            'pmt_sections': records}


def characterize(output, report):
    prior = json.loads((PREVIOUS / 'audio-order-results.json').read_text())
    fixtures = {name: PREVIOUS / 'audio-originals' / (name + '.ts')
                for name in ('forward', 'reverse')}
    for name, path in fixtures.items():
        assert sha(path.read_bytes()) == prior['observations'][name]['sha256']
    output.mkdir(parents=True, exist_ok=False)
    # Persistir el derivado antes de observarlo; no tocar los padres.
    remaining = output / 'remaining.ts'
    subprocess.run(['ffmpeg', '-hide_banner', '-loglevel', 'error', '-n',
                    '-i', str(fixtures['forward']), '-map', '0:i:263',
                    '-streamid', '0:263', '-metadata:s:a:0', 'language=spa',
                    '-c', 'copy', '-f', 'mpegts', str(remaining)],
                   check=True, timeout=30)
    identity = {'remaining.ts': sha(remaining.read_bytes())}
    (output / 'manifest.json').write_text(json.dumps(identity, indent=2) + '\n')
    fixtures['remaining'] = remaining
    observations = {name: inspect(path) for name, path in fixtures.items()}
    for name, pids in [('forward', [257, 263]), ('reverse', [263, 257]),
                       ('remaining', [263])]:
        for record in observations[name]['pmt_sections']:
            assert [t['pid'] for t in record['tracks']] == pids
            assert all(t['languages'] == ['spa'] for t in record['tracks'])
    # Contraste independiente del derivado con el consumidor multimedia.
    streams = json.loads(subprocess.check_output([
        'ffprobe', '-v', 'error', '-show_programs', '-of', 'json',
        str(remaining)], timeout=30))['programs'][0]['streams']
    assert len(streams) == 1 and int(streams[0]['id'], 16) == 263
    assert streams[0]['tags']['language'] == 'spa'
    result = {'observations': observations, 'ffprobe_remaining': {
        'pid': 263, 'language': 'spa', 'streams': 1},
        'ffmpeg': subprocess.check_output(['ffmpeg', '-version']).decode().splitlines()[0],
        'ffprobe': subprocess.check_output(['ffprobe', '-version']).decode().splitlines()[0],
        'limit': 'Independent PSI inspection and FFmpeg remux, no Roku execution. '
                 'Separate representations, not a measured native producer transition.'}
    report.write_text(json.dumps(result, sort_keys=True, indent=2) + '\n')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path)
    parser.add_argument('report', type=Path)
    args = parser.parse_args()
    characterize(args.output, args.report)

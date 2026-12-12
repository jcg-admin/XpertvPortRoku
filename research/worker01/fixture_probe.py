"""Inspección independiente de medios propios, sin ejecutar TsAudioProxy."""
import hashlib
import json
import subprocess
import tempfile
from pathlib import Path


def main():
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / 'synthetic.ts'
        subprocess.run(['ffmpeg', '-v', 'error', '-f', 'lavfi', '-i', 'sine=330:d=0.5', '-f', 'lavfi', '-i', 'sine=660:d=0.5', '-map', '0:a', '-map', '1:a', '-metadata:s:a:0', 'language=eng', '-metadata:s:a:1', 'language=spa', '-c:a', 'aac', '-f', 'mpegts', str(path)], check=True, timeout=20)
        raw = path.read_bytes()
        streams = json.loads(subprocess.check_output(['ffprobe', '-v', 'error', '-show_streams', '-of', 'json', str(path)], timeout=20))['streams']
        tracks = [{'id': s['id'], 'language': s['tags']['language'], 'codec': s['codec_name']} for s in streams]
        assert len(raw) % 188 == 0 and all(raw[i] == 71 for i in range(0, len(raw), 188))
        assert [(s['id'], s['language']) for s in tracks] == [('0x100', 'eng'), ('0x101', 'spa')]
        print(json.dumps({'scope': 'fixture only; proxy not executed', 'sha256': hashlib.sha256(raw).hexdigest(), 'bytes': len(raw), 'packets': len(raw)//188, 'tracks': tracks}, indent=2))


if __name__ == '__main__':
    main()

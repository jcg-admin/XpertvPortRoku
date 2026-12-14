"""Hipótesis nuevas: HLS event completo y ZIP con CRC incorrecto."""

import io
from pathlib import Path
import re
import subprocess
import tempfile
import unittest
import zipfile


class IndependentContracts(unittest.TestCase):
    def test_event_playlist_retains_every_segment(self):
        # Reproduce las opciones HLS de LaunchTranscode con medios propios.
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            playlist = root / 'index.m3u8'
            subprocess.run(['ffmpeg', '-nostdin', '-v', 'error', '-y',
                '-f', 'lavfi', '-i', 'testsrc2=s=96x64:r=24:d=7',
                '-f', 'lavfi', '-i', 'sine=f=440:d=7', '-c:v', 'libx264',
                '-threads', '1', '-g', '48', '-c:a', 'aac', '-ac', '2',
                '-f', 'hls', '-hls_time', '2', '-hls_list_size', '0',
                '-hls_playlist_type', 'event', '-hls_segment_filename',
                str(root / 'seg_%05d.ts'), str(playlist)],
                check=True, timeout=40)
            text = playlist.read_text()
            self.assertIn('#EXT-X-PLAYLIST-TYPE:EVENT', text)
            self.assertIn('#EXT-X-ENDLIST', text)
            names = re.findall(r'^seg_\d+\.ts$', text, re.M)
            lengths = [float(n) for n in re.findall(r'#EXTINF:([\d.]+)', text)]
            self.assertEqual(names, [p.name for p in sorted(root.glob('*.ts'))])
            self.assertEqual(len(names), 4)
            self.assertEqual(len(lengths), len(names))
            self.assertTrue(all(n > 0 for n in lengths))
            self.assertAlmostEqual(sum(lengths), 7, places=2)
            for name in names:
                self.assertGreater((root / name).stat().st_size, 2048)
                subprocess.run(['ffprobe', '-v', 'error', '-show_entries',
                    'format=duration', '-of', 'csv=p=0', str(root / name)],
                    check=True, timeout=10, stdout=subprocess.DEVNULL)
            print('HLS EVENT', names, lengths)

    def test_zip_central_directory_not_sufficient_for_crc(self):
        # Diferente del ZIP truncado: conserva directorio y tamaño originales.
        stream = io.BytesIO()
        with zipfile.ZipFile(stream, 'w', zipfile.ZIP_STORED) as archive:
            archive.writestr('manifest', 'build_version=50\n')
            archive.writestr('fixture.bin', b'PAYLOADMARKER' + b'x' * 110000)
        original = stream.getvalue()
        modified = bytearray(original)
        modified[original.index(b'PAYLOADMARKER')] ^= 1
        self.assertEqual(len(modified), len(original))
        self.assertTrue(len(modified) > 100000 and modified[:2] == b'PK')
        self.assertTrue(zipfile.is_zipfile(io.BytesIO(modified)))
        with zipfile.ZipFile(io.BytesIO(original)) as archive:
            self.assertIsNone(archive.testzip())
        with zipfile.ZipFile(io.BytesIO(modified)) as archive:
            self.assertEqual(archive.read('manifest'), b'build_version=50\n')
            self.assertEqual(archive.testzip(), 'fixture.bin')
        print('ZIP CRC', len(original), 'central directory intact; CRC fails')


if __name__ == '__main__':
    unittest.main(verbosity=2)

"""Pruebas independientes, no sustituyen ejecución de C# ni WinForms."""
import io
import json
import os
from pathlib import Path
import re
import socket
import struct
import subprocess
import sys
import tempfile
import threading
import unittest
import zipfile

from inspect_pe import ManagedImage, digest
from audit import ROOT, OUT, write

sys.path.insert(0, str(ROOT/'research'))
import audio
import groups


class SessionModel:
    """Modelo discriminante del contrato propuesto, no implementación C#."""
    def __init__(self):
        self.owner = None
        self.cancelled = set()
        self.active_sid = None

    def start(self, request):
        if request in self.cancelled:
            return 409
        self.owner, self.active_sid = request, 'sid-'+request
        return 200

    def stop_request(self, request):
        self.cancelled.add(request)
        if self.owner == request:
            self.owner = self.active_sid = None
            return 200
        return 409

    def stop_sid(self, sid):
        if sid != self.active_sid:
            return 409
        self.owner = self.active_sid = None
        return 200


def read_version(data):
    """Oráculo independiente de versión; no ejecuta ReadEmbeddedBuildVersion."""
    try:
        with zipfile.ZipFile(io.BytesIO(data)) as archive:
            text = archive.read('manifest').decode('utf-8-sig')
        m = re.search(r'^build_version=([0-9]+)\r?$', text, re.M)
        return int(m[1]) if m and 0 < int(m[1]) <= 2147483647 else 0
    except (zipfile.BadZipFile, KeyError, UnicodeError):
        return 0


def fixture_zip(text):
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, 'w') as archive:
        archive.writestr('manifest', text)
    return buffer.getvalue()


class ContractTests(unittest.TestCase):
    def test_pe_mutation_detected(self):
        image = ManagedImage((ROOT/'XuperTV-Puente-PC.exe').read_bytes())
        row = image.method('06000001')
        raw = bytearray(image.data)
        raw[image.offset(row['rva'])+row['body_size']-1] ^= 1
        self.assertNotEqual(ManagedImage(raw).method('06000001')['body_sha256'],
                            row['body_sha256'])
        for token in ('06000000','0600004d','02000001'):
            with self.assertRaises(AssertionError):
                image.method(token)

    def test_pending_sid_model(self):
        m = SessionModel()
        self.assertEqual(m.start('a'),200)
        self.assertEqual(m.stop_request('a'),200)
        self.assertIsNone(m.active_sid)
        self.assertEqual(m.start('a'),409)
        self.assertEqual(m.stop_request('b'),409)
        self.assertEqual(m.start('b'),409)
        self.assertEqual(m.start('c'),200)
        self.assertEqual(m.stop_request('a'),409)
        self.assertEqual(m.stop_sid('sid-a'),409)
        self.assertEqual(m.active_sid,'sid-c')
        self.assertEqual(m.stop_sid('sid-c'),200)
        self.assertIsNone(m.owner)

    def test_response_lost_tcp_model(self):
        # Cliente local pierde la respuesta después de que el modelo acepta.
        m = SessionModel(); accepted=threading.Event(); released=threading.Event()
        observed=[]
        with socket.socket() as listener:
            listener.bind(('127.0.0.1',0)); listener.listen(1); listener.settimeout(3)
            def server():
                try:
                    conn,_=listener.accept()
                    with conn:
                        conn.settimeout(3)
                        request=b''
                        while b'\r\n\r\n' not in request:
                            part=conn.recv(256)
                            if not part: raise EOFError('solicitud incompleta')
                            request+=part
                        assert b'X-Request-Id: a' in request
                        m.start('a'); accepted.set()
                        assert released.wait(3)
                        try:
                            conn.sendall(b'HTTP/1.1 200 OK\r\nContent-Length: 5\r\n\r\nsid-a')
                            observed.append('write_returned')
                        except OSError:
                            observed.append('write_failed')
                except Exception as exc:
                    observed.append(type(exc).__name__)
            thread=threading.Thread(target=server); thread.start()
            try:
                with socket.create_connection(listener.getsockname(),timeout=3) as client:
                    client.sendall(b'POST /session HTTP/1.1\r\nHost: localhost\r\nX-Request-Id: a\r\nContent-Length: 0\r\n\r\n')
                    self.assertTrue(accepted.wait(3))
                    client.setsockopt(socket.SOL_SOCKET,socket.SO_LINGER,struct.pack('ii',1,0))
                released.set()
            finally:
                released.set();thread.join(4)
            self.assertFalse(thread.is_alive())
        self.assertIn(observed[0],('write_returned','write_failed'))
        self.assertEqual(m.active_sid,'sid-a')
        self.assertEqual(m.start('b'),200)
        self.assertEqual(m.stop_request('a'),409)
        self.assertEqual(m.active_sid,'sid-b')
        write('bridge_session.json',{'kind':'TCP loopback + proposal model; not C#','response':observed[0],
            'accepted_without_client_sid':True,'old_cancel_preserves_successor':True,
            'source_observation':'HandleSession publishes activeSid then SendJson; HandleClient catch does not retire on write failure',
            'proposal':'Client request ID scoped to client/session; stop before SID checks request identity; bounded tombstones and idempotence; preserve SID and legacy global behavior; coordinator approval required',
            'production_change':False,'next':'Run actual bridge with gated SendJson and synthetic FFmpeg; verify 409, 503, EOF, owner, child and directory.'})

    def test_embedded_resource(self):
        data=(ROOT/'XuperTV-Instalador.exe').read_bytes()
        resource=ManagedImage(data).single_resource()
        with zipfile.ZipFile(io.BytesIO(resource)) as archive:
            self.assertIsNone(archive.testzip())
        managed=json.loads((ROOT/'research/runs/managed.json').read_bytes())
        historical=managed['historical']['Installer']['resources']
        self.assertIn([len(resource),digest(resource)],historical.values())
        matching=[p.name for p in ROOT.glob('*.zip') if p.read_bytes()==resource]
        self.assertTrue(matching)
        version=read_version(resource)
        self.assertGreater(version,0)
        reference_versions={p.name:read_version(p.read_bytes()) for p in ROOT.glob('*.zip')}
        self.assertEqual(reference_versions,{'XuperTV-v3-fixed.zip':47,'XuperTV-vManguangua-fixed.zip':49})
        write('installer_contracts.json',{'kind':'direct embedded bytes and independent version oracle; not C#',
            'resource_sha256':digest(resource),'resource_size':len(resource),'matching_reference_zip':matching,
            'build_version':version,'reference_versions':reference_versions,'historical_resource_metadata_matches':True,'zip_crc':'passed',
            'findings':[{'id':'D04-H01','source':'PostPluginInstall WebException branch','observation':'StreamReader is disposed; response itself lacks explicit using unlike success path','status':'candidate for runtime discrimination, not proven leak'},
                        {'id':'D04-H02','source':'RetireDownload','observation':'path cleared after IOException/UnauthorizedAccessException','status':'candidate for failure-injection and retry policy; no change'}]})

    def test_version_negative_oracle(self):
        for text,expected in [('build_version=42\n',42),('build_version=42\r\n',42),
                              ('build_version=0',0),('build_version=-1',0),
                              ('build_version=2147483648',0),('not_build_version=42',0),('name=x',0)]:
            self.assertEqual(read_version(fixture_zip(text)),expected)
        self.assertEqual(read_version(b'not zip'),0)

    def test_audio_hls_six_tones(self):
        # Reutilizar el fixture y las opciones de salida extraídas de la fuente.
        # El mapa es explícito: no se ejecuta AudioMap/ProbeAudioTracks en C#.
        with tempfile.TemporaryDirectory() as dirname:
            tmp=Path(dirname); groups.fixture(tmp)
            flags=audio.arguments(False)
            order=[2,4,1,3,5,0]; language=['spa','spa','eng','und','fra','por']
            mapping=[]
            for i,idx in enumerate(order):
                mapping+=['-map',f'0:a:{idx}?','-disposition:a:'+str(i),'default' if i==0 else '0']
                if language[i]!='und': mapping+=['-metadata:s:a:'+str(i),'language='+language[i]]
            pos=flags.index('0:a?');flags[pos-1:pos+1]=mapping
            audio.run(tmp,'ffmpeg','-v','error','-i','source.ts',*flags)
            tracks=audio.tracks(tmp,'index.m3u8')
            freqs=[audio.tone(tmp,'index.m3u8',i) for i in range(6)]
            self.assertEqual(len(tracks),6)
            self.assertTrue(all(t['channels']==2 for t in tracks))
            expected=[600,800,500,700,900,400]
            self.assertTrue(all(abs(a-b)<=4 for a,b in zip(freqs,expected)))
            self.assertNotIn('#EXT-X-MEDIA:',(tmp/'index.m3u8').read_text())
            segment_tracks=audio.tracks(tmp,'seg_00000.ts')
            pids=[t['id'] for t in segment_tracks]
            self.assertEqual(len(set(pids)),6)
            actual_lang=[t.get('tags',{}).get('language','und') for t in tracks]
            self.assertEqual(actual_lang,language)
            grouped=[]
            for count in (4,6):
                target=tmp/str(count);target.mkdir()
                variants=['v:0,agroup:main'];maps=[]
                for i,lang in enumerate(language[:count]):
                    maps+=['-map',f'0:a:{i}']
                    variants.append(f'a:{i},agroup:main,default:{"yes" if i==0 else "no"},language:{lang}')
                audio.run(target,'ffmpeg','-v','error','-i',tmp/'index.m3u8','-map','0:v',*maps,
                          '-c','copy','-f','hls','-hls_time','2','-hls_playlist_type','event',
                          '-master_pl_name','master.m3u8','-var_stream_map',' '.join(variants),
                          '-hls_segment_filename','chunk_%v_%03d.ts','variant_%v.m3u8')
                master=(target/'master.m3u8').read_text();media=[line for line in master.splitlines() if line.startswith('#EXT-X-MEDIA:')]
                self.assertEqual(len(media),count);self.assertEqual(master.count('DEFAULT=YES'),1)
                self.assertEqual(len(audio.tracks(target,'master.m3u8')),count)
                frequencies=[audio.tone(target,f'variant_{i+1}.m3u8',0) for i in range(count)]
                self.assertTrue(all(abs(a-b)<=4 for a,b in zip(frequencies,expected)))
                grouped.append({'count':count,'media_attributes':media,'frequency_hz':frequencies,
                                'omitted_hz':expected[count:],'autoselect_mentions':master.count('AUTOSELECT=')})
            write('bridge_audio_resources.json',{'kind':'FFmpeg actual; C# output flags extracted, explicit mapping oracle',
                'input_tracks':6,'output_tracks':len(tracks),'channels':[t['channels'] for t in tracks],
                'languages':actual_lang,'frequencies_hz':freqs,'expected_hz':expected,
                'input_audio_ordinals':order,'distinct_output_pids':len(set(pids)),'segment_pids':pids,
                'hls_master_groups':False,'experimental_grouped_variants':grouped,'limitation':'No execution of ProbeAudioTracks/AudioMap/LaunchTranscode in C#; no Roku playback or Windows process handles.'})

    def test_ffmpeg_child_reaped(self):
        before=set(os.listdir('/proc/self/fd'))
        with tempfile.TemporaryDirectory() as path:
            with subprocess.Popen(['ffmpeg','-v','error','-nostdin','-re','-f','lavfi','-i',
                                   'sine=frequency=440','-t','20','-f','null','-'],cwd=path,
                                  stderr=subprocess.PIPE,stdout=subprocess.DEVNULL) as proc:
                self.assertIsNone(proc.poll());pid=proc.pid
                proc.terminate();proc.communicate(timeout=5)
                self.assertIsNotNone(proc.returncode)
            self.assertFalse(Path('/proc',str(pid)).exists())
        self.assertEqual(set(os.listdir('/proc/self/fd')),before)
        write('ffmpeg-child.json',{'process_reaped':True,'descriptor_snapshot_equal':True,'scope':'Python Popen Linux single cycle; not .NET leak qualification'})

    def test_ui_epoch_model(self):
        # Oráculo de una cola de UI, no WinForms ni ejecución C#.
        generation=1; queue=[(1,'old')]; generation+=1; queue.append((2,'current'))
        self.assertEqual([value for token,value in reversed(queue) if token==generation],['current'])
        generation+=1
        self.assertEqual([value for token,value in queue if token==generation],[])


if __name__=='__main__':
    unittest.main(verbosity=2)

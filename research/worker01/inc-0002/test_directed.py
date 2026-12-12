"""Contratos candidatos y pruebas de transporte local; no ejecutan Roku OS."""
import hashlib
import http.client
import re
import socket
import subprocess
import tempfile
import threading
import unittest
from contextlib import contextmanager
from dataclasses import dataclass
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
FIXTURE_SHA = 'ef1e736c0642685fc2149a3b5b49f19a34d90ffdc813554f972a5cbed8566366'


@dataclass(frozen=True)
class RequestKey:
    host: str
    client: str
    request: str
    order: int = 1


class SessionModel:
    """Oráculo secuencial propuesto X01; no implementa el puente real."""
    def __init__(self):
        self.records = {}
        self.active = {}
        self.high_water = {}

    @staticmethod
    def identity(key):
        # El orden autorizado es un atributo, no parte de la identidad.
        return key.host, key.client, key.request

    def cancel(self, key):
        identity = self.identity(key)
        record = self.records.get(identity)
        if record is not None and record[2] != key.order:
            return False
        self.records[identity] = ('cancelled', None, key.order)
        fence = (key.host, key.client)
        self.high_water[fence] = max(key.order, self.high_water.get(fence, 0))
        if self.active.get(key.host, (None, None))[0] == key:
            del self.active[key.host]
        return True

    def accept(self, key, sid):
        identity = self.identity(key)
        if identity in self.records:
            return self.records[identity] == ('accepted', sid, key.order)
        fence = (key.host, key.client)
        if key.order <= self.high_water.get(fence, 0):
            return False
        self.high_water[fence] = key.order
        previous = self.active.get(key.host)
        if previous:
            old = previous[0]
            self.records[self.identity(old)] = ('retired', None, old.order)
        self.records[identity] = ('accepted', sid, key.order)
        self.active[key.host] = (key, sid)
        return True

    def expire(self, key):
        # La expiración del productor no permite reutilizar su identidad.
        if self.cancel(key):
            self.records[self.identity(key)] = ('expired', None, key.order)


def accept_reply(current, current_gen, event_key, event_gen, cancelled):
    return (current == event_key and current_gen == event_gen
            and not cancelled)


def classify_hls(active, reply):
    """Contrato candidato: epoch monotónico autenticado por origen."""
    if reply[0] != active[0] or reply[1] != active[1]:
        return 'stale_request'
    if active[2] is None or reply[2] is None:
        return 'unknown'
    if reply[2] < active[2]:
        return 'stale_epoch'
    if reply[2] > active[2]:
        return 'restart'
    return 'same_epoch'


class RangeOrigin(BaseHTTPRequestHandler):
    """Origen de laboratorio: A y B tienen igual longitud y distintos ETag."""
    def log_message(self, *args):
        pass

    def do_GET(self):
        state = self.server.state
        state['seen'].append(dict(self.headers))
        tag = state.get('tag')
        content = state['body']
        match = re.fullmatch(r'bytes=(\d+)-(\d+)', self.headers['Range'])
        lo, hi = map(int, match.groups())
        hi = min(hi, len(content) - 1)
        conditional = self.headers.get('If-Range')
        partial = not conditional or conditional == tag
        if state.get('force_partial'):
            partial = True
        payload = content[lo:hi + 1] if partial else content
        state['status'] = 206 if partial else 200
        self.send_response(state['status'])
        if tag is not None:
            self.send_header('ETag', tag)
        if partial:
            value = state.get('range_override', f'bytes {lo}-{hi}/{len(content)}')
            self.send_header('Content-Range', value)
        self.send_header('Content-Length', str(len(payload)))
        self.end_headers()
        if state.get('truncate'):
            payload = payload[:-1]
        self.wfile.write(payload)


@contextmanager
def origin():
    with ThreadingHTTPServer(('127.0.0.1', 0), RangeOrigin) as server:
        server.state = {'tag': '"a"', 'body': b'a' * 1024, 'seen': []}
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            yield server
        finally:
            server.shutdown()
            thread.join(3)


def sample(server, lo, hi, validator=None):
    headers = {'Range': f'bytes={lo}-{hi}', 'Accept-Encoding': 'identity'}
    if validator is not None:
        headers['If-Range'] = validator
    conn = http.client.HTTPConnection(*server.server_address, timeout=3)
    try:
        conn.request('GET', '/synthetic.ts', headers=headers)
        response = conn.getresponse()
        try:
            data = response.read()
        except http.client.IncompleteRead:
            return None
        tag = response.getheader('ETag')
        match = re.fullmatch(r'bytes (\d+)-(\d+)/(\d+)',
                             response.getheader('Content-Range', ''))
        if response.status != 206 or not match:
            return None
        start, end, total = map(int, match.groups())
        if start != lo or end != min(hi, total - 1) or len(data) != end - start + 1:
            return None
        if not tag or not re.fullmatch(r'"[!#-~]*"', tag):
            return None
        if validator is not None and validator != tag:
            return None
        return tag, total, data
    finally:
        conn.close()


def duration_disposition(head, tail, first_pts, last_pts, *, cancelled=False,
                         continuity_proven=False):
    if cancelled or not head or not tail or head[:2] != tail[:2]:
        return 'unknown', None
    if last_pts <= first_pts:
        return 'unknown', None
    seconds = (last_pts - first_pts) // 90000
    if not 60 < seconds < 43200:
        return 'unknown', None
    # El validador no demuestra continuidad de PTS en el intervalo omitido.
    if not continuity_proven:
        return 'unqualified_estimate', seconds
    return 'estimate', seconds


def crc32_mpeg(data):
    value = 0xffffffff
    for byte in data:
        value ^= byte << 24
        for _ in range(8):
            value = ((value << 1) ^ (0x04c11db7 if value >> 31 else 0)) & 0xffffffff
    return value


def fixture():
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / 'synthetic.ts'
        subprocess.run(['ffmpeg', '-v', 'error', '-f', 'lavfi', '-i', 'sine=330:d=0.5',
                        '-f', 'lavfi', '-i', 'sine=660:d=0.5', '-map', '0:a', '-map', '1:a',
                        '-metadata:s:a:0', 'language=eng', '-metadata:s:a:1', 'language=spa',
                        '-c:a', 'aac', '-f', 'mpegts', str(path)], check=True, timeout=20)
        return path.read_bytes()


class Directed(unittest.TestCase):
    def setUp(self):
        self.a = RequestKey('A', 'client', 'r1')
        self.b = RequestKey('A', 'client', 'r2', 2)
        self.c = RequestKey('B', 'client', 'r1')
        self.server = SessionModel()

    def test_x01_cancel_before_accept(self):
        self.server.cancel(self.a)
        self.assertFalse(self.server.accept(self.a, 's1'))
        self.assertEqual(self.server.active, {})

    def test_x01_accept_before_response(self):
        self.assertTrue(self.server.accept(self.a, 's1'))
        self.server.cancel(self.a)
        self.assertFalse(self.server.accept(self.a, 's1'))
        self.assertEqual(self.server.active, {})

    def test_x01_successor_survives_repeat(self):
        self.server.accept(self.a, 's1')
        self.server.accept(self.b, 's2')
        self.server.cancel(self.a)
        self.server.cancel(self.a)
        self.assertEqual(self.server.active['A'], (self.b, 's2'))

    def test_x01_host_and_client_bound(self):
        self.server.accept(self.a, 's1')
        self.server.accept(self.c, 's3')
        self.server.cancel(RequestKey('A', 'other', 'r1'))
        self.server.cancel(self.a)
        self.assertEqual(self.server.active['B'], (self.c, 's3'))

    def test_x01_retry_and_expiry(self):
        self.assertTrue(self.server.accept(self.a, 's1'))
        self.assertTrue(self.server.accept(self.a, 's1'))
        self.assertFalse(self.server.accept(self.a, 'other-sid'))
        self.server.expire(self.a)
        self.assertFalse(self.server.accept(self.a, 's1'))

    def test_x01_delayed_predecessor_cannot_replace_successor(self):
        self.assertTrue(self.server.accept(self.b, 's2'))
        self.assertFalse(self.server.accept(self.a, 's1'))
        self.assertEqual(self.server.active['A'], (self.b, 's2'))

    def test_x01_late_reply_generation_node(self):
        self.assertFalse(accept_reply(self.b, 8, self.a, 8, False))
        self.assertFalse(accept_reply(self.b, 8, self.b, 7, False))
        self.assertFalse(accept_reply(self.b, 8, self.b, 8, True))
        self.assertTrue(accept_reply(self.b, 8, self.b, 8, False))

    def test_hls_explicit_epoch(self):
        active = ('origin', 7, 9)
        for reply, expected in [(('origin', 7, 8), 'stale_epoch'),
                                (('origin', 7, 10), 'restart'),
                                (('origin', 7, 9), 'same_epoch'),
                                (('origin', 6, 10), 'stale_request'),
                                (('other', 7, 10), 'stale_request'),
                                (('origin', 7, None), 'unknown')]:
            with self.subTest(reply=reply):
                self.assertEqual(classify_hls(active, reply), expected)

    def test_vod_valid_206(self):
        with origin() as server:
            head = sample(server, 0, 511)
            tail = sample(server, 512, 1023, head[0])
            self.assertEqual(server.state['seen'][-1]['If-Range'], '"a"')
            self.assertEqual(duration_disposition(head, tail, 90000, 8190000),
                             ('unqualified_estimate', 90))

    def test_vod_changed_entity_200(self):
        with origin() as server:
            head = sample(server, 0, 511)
            server.state.update(tag='"b"', body=b'b' * 1024)
            self.assertIsNone(sample(server, 512, 1023, head[0]))
            self.assertEqual(server.state['status'], 200)

    def test_vod_changed_entity_nonconforming_206(self):
        with origin() as server:
            head = sample(server, 0, 511)
            server.state.update(tag='"b"', body=b'b' * 1024, force_partial=True)
            self.assertIsNone(sample(server, 512, 1023, head[0]))
            self.assertEqual(server.state['status'], 206)

    def test_vod_missing_weak_validator(self):
        with origin() as server:
            for tag in [None, 'W/"a"']:
                server.state['tag'] = tag
                self.assertIsNone(sample(server, 0, 511))

    def test_vod_invalid_range_truncated(self):
        with origin() as server:
            server.state['range_override'] = 'bytes 1-512/1024'
            self.assertIsNone(sample(server, 0, 511))
            del server.state['range_override']
            server.state['truncate'] = True
            self.assertIsNone(sample(server, 0, 511))

    def test_vod_cancel_pts_and_total(self):
        a = ('"a"', 1024, b'a')
        b = ('"a"', 2048, b'b')
        self.assertEqual(duration_disposition(a, b, 0, 8190000)[0], 'unknown')
        self.assertEqual(duration_disposition(a, a, 90000, 8190000, cancelled=True)[0], 'unknown')
        self.assertEqual(duration_disposition(a, a, 8190000, 90000)[0], 'unknown')

    def test_ts_fixture_crc_and_partial_io(self):
        raw = fixture()
        self.assertEqual(hashlib.sha256(raw).hexdigest(), FIXTURE_SHA)
        packets = [raw[i:i+188] for i in range(0, len(raw), 188)]
        self.assertEqual(len(packets), 61)
        self.assertTrue(all(len(p) == 188 and p[0] == 71 for p in packets))
        for pid in (0, 4096):
            packet = next(p for p in packets if ((p[1] & 31) << 8 | p[2]) == pid and p[1] & 64)
            start = 5 + packet[4]
            length = 3 + (int.from_bytes(packet[start+1:start+3], 'big') & 4095)
            self.assertEqual(crc32_mpeg(packet[start:start+length]), 0)
        sender, receiver = socket.socketpair()
        with sender, receiver:
            sender.settimeout(3)
            receiver.settimeout(3)
            received = bytearray()
            def read():
                while (chunk := receiver.recv(113)):
                    received.extend(chunk)
            reader = threading.Thread(target=read)
            reader.start()
            for offset in range(0, len(raw), 17):
                sender.sendall(raw[offset:offset+17])
            sender.shutdown(socket.SHUT_WR)
            reader.join(4)
            self.assertFalse(reader.is_alive())
            self.assertEqual(received, raw)

    def test_ts_backpressure_and_cancel(self):
        sender, receiver = socket.socketpair()
        with sender, receiver:
            sender.setblocking(False)
            sender.setsockopt(socket.SOL_SOCKET, socket.SO_SNDBUF, 4096)
            blocked = False
            sent = 0
            for _ in range(100):
                try:
                    sent += sender.send(b'x' * 65536)
                except BlockingIOError:
                    blocked = True
                    break
            self.assertTrue(blocked)
            self.assertGreater(sent, 0)
            sender.close()
            receiver.settimeout(3)
            drained = 0
            while chunk := receiver.recv(4096):
                drained += len(chunk)
            self.assertEqual(drained, sent)

    def test_ts_listener_replacement_and_close(self):
        # TCP real, pero no el listener ni el scheduler de Roku.
        with socket.socket() as listener:
            listener.settimeout(3)
            listener.bind(('127.0.0.1', 0))
            listener.listen(2)
            with socket.create_connection(listener.getsockname(), timeout=3) as first:
                old, _ = listener.accept()
                with socket.create_connection(listener.getsockname(), timeout=3) as second:
                    new, _ = listener.accept()
                    with old, new:
                        old.close()
                        self.assertEqual(first.recv(1), b'')
                        second.sendall(b'new')
                        self.assertEqual(new.recv(3), b'new')
                        new.close()
                        self.assertEqual(second.recv(1), b'')

    def test_vod_temp_cleanup_on_error_model(self):
        # El directorio temporal Python no acredita DeleteFile en Roku.
        with self.assertRaises(ValueError):
            with tempfile.TemporaryDirectory() as tmp:
                path = Path(tmp) / 'partial.ts'
                path.write_bytes(b'incomplete')
                raise ValueError('invalid range')
        self.assertFalse(path.exists())

    def test_audio_event_identity_model(self):
        # Una elección manual no debe ser reemplazada por notificaciones.
        def choose(current, event, manual, tracks):
            if current != event or manual:
                return None
            return next((track for track in tracks if track[1] == 'spa'), None)
        tracks = [('old-track', 'spa')]
        self.assertIsNone(choose(8, 7, False, tracks))
        self.assertIsNone(choose(8, 8, True, tracks))
        self.assertEqual(choose(8, 8, False, [('new-track', 'spa')]), ('new-track', 'spa'))


if __name__ == '__main__':
    unittest.main(verbosity=2)

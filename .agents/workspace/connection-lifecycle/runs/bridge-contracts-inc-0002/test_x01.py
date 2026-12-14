"""Contrato de propuesta: transporte TCP local, procesos y directorios reales."""
import argparse
import http.client
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import os
from pathlib import Path
import socket
import subprocess
import sys
import tempfile
import threading
import unittest

from x01_model import LegacyRegistry, Registry, Request


class Producer:
    def __init__(self, root, sid):
        self.path = root / sid
        self.path.mkdir()
        self.proc = subprocess.Popen([sys.executable, '-c',
                                      'import time; time.sleep(60)'],
                                     stdout=subprocess.DEVNULL,
                                     stderr=subprocess.DEVNULL)

    def close(self):
        if self.proc.poll() is None:
            self.proc.terminate()
            self.proc.wait(timeout=3)
        self.path.rmdir()


class Cases(unittest.TestCase):
    registry = Registry

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.now = 100
        self.producers = []
        self.accepted = threading.Event()
        self.release = threading.Event()
        self.errors = []
        self.r = self.registry(lambda: self.now, self.make)
        owner = self

        class Handler(BaseHTTPRequestHandler):
            def log_message(self, *args):
                pass

            def do_POST(self):
                try:
                    length = int(self.headers['Content-Length'])
                    data = json.loads(self.rfile.read(length))
                    req = Request(**data['request'])
                    if self.path == '/session':
                        code, sid = owner.r.start(req, data['payload'])
                        if data.get('hold'):
                            owner.accepted.set()
                            if not owner.release.wait(3):
                                raise TimeoutError('response gate')
                    elif self.path == '/cancel':
                        code = owner.r.cancel(req, data.get('sid'))
                        sid = None
                    else:
                        code, sid = 404, None
                    raw = json.dumps({'sid': sid}).encode()
                    self.send_response(code)
                    self.send_header('Content-Length', str(len(raw)))
                    self.end_headers()
                    self.wfile.write(raw)
                except (BrokenPipeError, ConnectionResetError):
                    pass
                except Exception as exc:
                    owner.errors.append(repr(exc))
                    raise

        self.server = ThreadingHTTPServer(('127.0.0.1', 0), Handler)
        self.server.daemon_threads = False
        self.thread = threading.Thread(target=self.server.serve_forever,
                                       kwargs={'poll_interval': .02})
        self.thread.start()

    def tearDown(self):
        self.release.set()
        self.server.shutdown()
        self.server.server_close()
        self.thread.join(3)
        self.now += 120
        self.r.sweep()
        self.assertFalse(self.thread.is_alive())
        self.assertFalse(self.errors)
        self.assertTrue(all(p.proc.poll() is not None for p in self.producers))
        self.assertFalse(list(self.root.iterdir()))
        self.tmp.cleanup()

    def make(self, sid):
        p = Producer(self.root, sid)
        self.producers.append(p)
        return p

    def req(self, id='a', host='host-a', client='client-a'):
        return Request(host, client, id, 130)

    def call(self, path, request, **extra):
        c = http.client.HTTPConnection(*self.server.server_address, timeout=4)
        try:
            c.request('POST', path, json.dumps({'request': request.__dict__,
                                               **extra}),
                      {'Content-Type': 'application/json'})
            res = c.getresponse()
            return res.status, json.loads(res.read())['sid']
        finally:
            c.close()

    def start(self, request, payload='fixture'):
        return self.call('/session', request, payload=payload)

    def cancel(self, request, **kw):
        return self.call('/cancel', request, **kw)[0]

    def test_01_cancel_before_accept(self):
        a = self.req()
        self.assertEqual(self.cancel(a), 200)
        self.assertEqual(self.start(a), (409, None))
        self.assertFalse(self.producers)

    def test_02_accepted_before_response(self):
        a = self.req()
        result = []
        t = threading.Thread(target=lambda: result.append(
            self.call('/session', a, payload='fixture', hold=True)))
        t.start()
        try:
            self.assertTrue(self.accepted.wait(2))
            self.assertEqual(self.cancel(a), 200)
            self.assertIsNotNone(self.producers[0].proc.poll())
            self.assertFalse(self.producers[0].path.exists())
        finally:
            self.release.set()
            t.join(5)
        self.assertFalse(t.is_alive())
        self.assertEqual(result[0][0], 200)
        self.assertFalse(self.r.current(a, result[0][1]))

    def test_03_late_response_replacement(self):
        a, b = self.req(), self.req('b')
        result = []
        t = threading.Thread(target=lambda: result.append(
            self.call('/session', a, payload='fixture', hold=True)))
        t.start()
        try:
            self.assertTrue(self.accepted.wait(2))
            _, sid = self.start(b)
            self.assertEqual(self.cancel(a), 200)
            self.assertTrue(self.r.current(b, sid))
            self.assertIsNone(self.producers[-1].proc.poll())
        finally:
            self.release.set()
            t.join(5)
        self.assertFalse(t.is_alive())
        self.assertFalse(self.r.current(a, result[0][1]))

    def test_04_host_change(self):
        a, b = self.req(), self.req(host='host-b')
        self.start(a)
        _, sid = self.start(b)
        self.assertEqual(self.cancel(a), 200)
        self.assertTrue(self.r.current(b, sid))

    def test_05_same_host_replacement(self):
        a, b = self.req(), self.req('b')
        self.start(a)
        _, sid = self.start(b)
        self.assertEqual(self.cancel(a), 200)
        self.assertTrue(self.r.current(b, sid))
        self.assertIsNotNone(self.producers[0].proc.poll())

    def test_06_duplicates(self):
        a = self.req()
        first = self.start(a)
        self.assertEqual(self.start(a), first)
        self.assertEqual(self.start(a, 'different'), (409, None))
        self.assertEqual(len(self.producers), 1)
        self.assertEqual(self.cancel(a), 200)
        self.assertEqual(self.cancel(a), 200)
        self.assertEqual(self.start(a), (409, None))

    def test_07_cancel_after_sid(self):
        a = self.req()
        _, sid = self.start(a)
        self.assertEqual(self.cancel(a, sid='other'), 409)
        self.assertTrue(self.r.current(a, sid))
        self.assertEqual(self.cancel(a, sid=sid), 200)
        self.assertEqual(self.cancel(a, sid=sid), 200)
        self.assertFalse(self.r.current(a, sid))

    def test_08_expiry(self):
        a = self.req()
        self.start(a)
        self.now = 130
        self.r.sweep()
        self.assertFalse(self.r.rows)
        self.assertEqual(self.start(a), (409, None))
        self.assertEqual(self.cancel(a), 409)
        self.assertIsNotNone(self.producers[0].proc.poll())

    def test_09_client_isolation(self):
        a, b = self.req(), self.req(client='client-b')
        _, sid = self.start(a)
        self.assertEqual(self.cancel(b), 200)
        self.assertTrue(self.r.current(a, sid))

    def test_10_concurrent_cancel_start(self):
        a = self.req()
        barrier = threading.Barrier(3)
        results = []
        def run(action):
            barrier.wait(timeout=3)
            results.append(action())
        workers = [threading.Thread(target=run, args=(action,))
                   for action in (lambda: self.start(a), lambda: self.cancel(a))]
        for t in workers:
            t.start()
        barrier.wait(timeout=3)
        for t in workers:
            t.join(5)
        self.assertEqual(len(results), 2)
        self.assertNotIn(a.host, self.r.active)
        self.assertEqual(self.start(a), (409, None))


    def test_11_cancel_during_preparation(self):
        a = self.req()
        code, sid = self.r.reserve(a, 'fixture')
        self.assertEqual(code, 201)
        candidate = self.make(sid)
        self.assertEqual(self.cancel(a), 200)
        self.assertEqual(self.r.publish(a, sid, candidate), (409, None))
        self.assertIsNotNone(candidate.proc.poll())
        self.assertFalse(candidate.path.exists())

    def test_12_replace_during_preparation(self):
        a, b = self.req(), self.req('b')
        code, sid = self.r.reserve(a, 'fixture')
        self.assertEqual(code, 201)
        candidate = self.make(sid)
        self.assertEqual(self.start(a), (202, None))
        _, successor = self.start(b)
        self.assertEqual(self.r.publish(a, sid, candidate), (409, None))
        self.assertIsNotNone(candidate.proc.poll())
        self.assertTrue(self.r.current(b, successor))

if __name__ == '__main__':
    if '--legacy' in sys.argv:
        sys.argv.remove('--legacy')
        Cases.registry = LegacyRegistry
    unittest.main(verbosity=2)

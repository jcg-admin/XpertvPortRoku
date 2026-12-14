"""Evidencias locales independientes de C# para audio y transporte."""
import http.client
import os
from pathlib import Path
import socket
import subprocess
import threading
import unittest


class IndependentTests(unittest.TestCase):
    def test_probe_stalled_input_can_be_reaped(self):
        # La tubería sin datos representa un sondeo que no progresa.
        before = set(os.listdir('/proc/self/fd'))
        with subprocess.Popen(['ffmpeg', '-v', 'error', '-nostdin', '-f',
                               'mpegts', '-i', 'pipe:0', '-f', 'null', '-'],
                              stdin=subprocess.PIPE, stdout=subprocess.DEVNULL,
                              stderr=subprocess.PIPE) as child:
            pid = child.pid
            self.assertIsNone(child.poll())
            child.kill()
            child.communicate(timeout=3)
            self.assertIsNotNone(child.returncode)
        self.assertFalse(Path('/proc', str(pid)).exists())
        self.assertEqual(before, set(os.listdir('/proc/self/fd')))

    def test_truncated_http_error(self):
        before = set(os.listdir('/proc/self/fd'))
        with socket.socket() as listener:
            listener.bind(('127.0.0.1', 0)); listener.listen(1)
            listener.settimeout(3)
            errors = []
            def serve():
                try:
                    peer, _ = listener.accept()
                    with peer:
                        peer.settimeout(3)
                        data = b''
                        while b'\r\n\r\n' not in data:
                            part = peer.recv(1024)
                            if not part:
                                raise EOFError('request')
                            data += part
                        peer.sendall(b'HTTP/1.1 503 Service Unavailable\r\n'
                                     b'Content-Length: 10\r\nConnection: close\r\n\r\nfail')
                except Exception as exc:
                    errors.append(str(exc))
            thread = threading.Thread(target=serve); thread.start()
            conn = http.client.HTTPConnection(*listener.getsockname(), timeout=3)
            try:
                conn.request('GET', '/synthetic')
                response = conn.getresponse()
                self.assertEqual(response.status, 503)
                with self.assertRaises(http.client.IncompleteRead) as exc:
                    response.read()
                self.assertEqual(exc.exception.partial, b'fail')
                response.close()
            finally:
                conn.close(); thread.join(4)
            self.assertFalse(errors)
            self.assertFalse(thread.is_alive())
        self.assertEqual(before, set(os.listdir('/proc/self/fd')))


if __name__ == '__main__':
    unittest.main(verbosity=2)

"""Controles estáticos y contraejemplos independientes; no emulan Roku OS."""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
COMP = next(ROOT.glob('Xuper*/components'))
PLAYER = COMP / '5ac93.brs'


def routine(path, name):
    text = path.read_text()
    return re.search(rf'(?im)^(?:sub|function) {name}\(.*?^end (?:sub|function)\s*$', text, re.S | re.M).group()


class Contracts(unittest.TestCase):
    def test_stop_requires_sid_in_player(self):
        body = routine(PLAYER, 'OnControlChanged')
        self.assertRegex(body, r'if SafeStr\(m\.bridgeSid\) <> ""\s+StopPcBridge\(\)')
        self.assertIn('m.bridgeSessionHost = ""', body)

    def test_retirement_preserves_targeted_stop(self):
        body = routine(PLAYER, 'RetireVodSelection')
        self.assertIn('if SafeStr(m.bridgeSid) <> "" then StopPcBridge()', body)
        stop = routine(PLAYER, 'StopPcBridge')
        self.assertIn('t.bridgeHost = host', stop)
        self.assertIn('if sid <> "" then t.payload = { sid: sid }', stop)

    def test_late_bridge_event_is_guarded(self):
        body = routine(PLAYER, 'OnBridgeSessionResult')
        self.assertLess(body.index('IsSameNode'), body.index('m.bridgeSid ='))
        self.assertLess(body.index('res.generation <> m.vodGen'), body.index('m.bridgeSid ='))

    def test_hls_observational_equivalence(self):
        # Mismas observaciones, distinta identidad latente del productor.
        observations = [('origin', 90, 91), ('origin', None, None), ('origin', 1, 2)]
        restart = {'observations': observations, 'session': 'new'}
        stale = {'observations': list(observations), 'session': 'old'}
        self.assertEqual(restart['observations'], stale['observations'])
        self.assertNotEqual(restart['session'], stale['session'])
        for decide in (lambda xs: xs[-1][1] < xs[0][1], lambda xs: False):
            self.assertEqual(decide(restart['observations']), decide(stale['observations']))

    def test_equal_size_is_not_entity_identity(self):
        # El tamaño y PID coinciden, pero los PTS pertenecen a dos entidades.
        head = {'size': 1024, 'pid': 256, 'pts': 90000, 'etag': '"a"'}
        tail = {'size': 1024, 'pid': 256, 'pts': 8190000, 'etag': '"b"'}
        self.assertEqual(head['size'], tail['size'])
        self.assertEqual((tail['pts'] - head['pts']) // 90000, 90)
        self.assertNotEqual(head['etag'], tail['etag'])

    def test_vod_and_proxy_event_guards(self):
        for name, field in [('OnVodDurDone', 'm.vodDurTask'), ('OnTsProxyReady', 'm.tsProxyTask'), ('OnTsProxyError', 'm.tsProxyTask'), ('OnTsProxyTracks', 'm.tsProxyTask')]:
            with self.subTest(name=name):
                body = routine(PLAYER, name)
                self.assertIn(f'isSameNode({field})', body)
                self.assertIn('src.generation <> m.vodGen', body)

    def test_proxy_existing_guards(self):
        path = COMP / 'Tasks/TsAudioProxy.brs'
        self.assertIn('addr.SetHostName("127.0.0.1")', routine(path, 'RunTsProxy'))
        self.assertIn('sock.Close()', routine(path, 'RunTsProxy'))
        self.assertIn('parts[1] = m.requestPath', routine(path, 'ValidProxyRequest'))
        self.assertIn('nc.Close()', routine(path, 'PendingProxyClient'))
        self.assertIn('LCase(parsed.hostHeader) = origin', routine(path, 'ServeClient'))

    def test_native_audio_guard_does_not_prove_generation(self):
        body = routine(PLAYER, 'OnAvailableAudioTracks')
        self.assertIn('m.video.content = invalid', body)
        # El callback carece de identidad del contenido anterior: brecha,
        # no un fallo demostrado de entrega por SceneGraph.
        self.assertNotIn('event.GetData()', body)


if __name__ == '__main__':
    unittest.main(verbosity=2)

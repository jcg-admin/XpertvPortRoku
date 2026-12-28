"""Un JSON descartado no debe interrumpir la captura posterior."""
import unittest
from unittest.mock import MagicMock, patch

from telemetry import Console


class ConsoleMalformedTests(unittest.TestCase):
    def test_ambiguous_json_does_not_discard_next_event(self):
        malformed = (b'XPR_LAB_LIFECYCLE {"launch_source":"external_control",'
                     b'"launch_source":"home","previous_exit":"user_navigation"}')
        valid = b'XPR_LAB_LIFECYCLE {"launch_source":"home","previous_exit":"user_navigation"}'
        socket = MagicMock()
        socket.__enter__.return_value.recv.side_effect = [malformed + b"\n" + valid + b"\n", b""]
        console = Console("unused")
        with patch("telemetry.socket.create_connection", return_value=socket):
            console._listen()
        self.assertEqual(console.since(0), [
            {"kind": "lab_lifecycle", "launch_source": "home", "previous_exit": "user_navigation"},
        ])

    def test_records_only_safe_vod_selection_intent_and_player_result(self):
        socket = MagicMock()
        socket.__enter__.return_value.recv.side_effect = [
            b"[XuperVOD] No playable vari",
            b"ants found\r\n"
            b"[XuperPlay] isLive=false fmt=hls codec=H.264/AVC https://private.invalid\r\n"
            b"[XuperVideo] state=error mode=vod errCode= -5 token=private\r\n"
            b"[XuperVideo] state=playing mode=vod videoFormat=private audioFormat=private\r\n"
            b"[XuperProbe] key=private codec=H.264/AVC\r\n"
            b"[XuperBridge] Error: https://private.invalid\r\n",
            b"",
        ]
        console = Console("unused")
        with patch("telemetry.socket.create_connection", return_value=socket):
            console._listen()
        self.assertEqual(console.since(0), [
            {"kind": "vod_selection_empty"},
            {"kind": "play_intent", "format": "hls"},
            {"kind": "player_error", "code": -5},
            {"kind": "vod_player_event", "state": "playing"},
        ])

    def test_exact_vod_handoff_is_not_playing_or_play_intent(self):
        socket = MagicMock()
        socket.__enter__.return_value.recv.side_effect = [
            b"[XuperPlay] isLive=false fmt=mp4\r\n"
            b"XPR_NATIVE_VOD_HANDOFF url=https://private.invalid\r\n"
            b"XPR_NATIVE_VOD_HANDOFF \r\n"
            b" XPR_NATIVE_VOD_HANDOFF\r\n"
            b"XPR_NATIVE_VOD_HANDOFF_EXTRA\n"
            b"XPR_NATIVE_VOD_HAND",
            b"OFF\r\n"
            b"[XuperVideo] state=playing mode=vod\n",
            b"",
        ]
        console = Console("unused")
        with patch("telemetry.socket.create_connection", return_value=socket):
            console._listen()
        rows, timeline = console.snapshot_since(0)
        self.assertEqual(rows, [
            {"kind": "play_intent", "format": "mp4"},
            {"kind": "vod_handoff"},
            {"kind": "vod_player_event", "state": "playing"},
        ])
        self.assertEqual([dict((k, v) for k, v in row.items() if k != "elapsed_ms")
                          for row in timeline], rows)
        self.assertTrue(all(type(row["elapsed_ms"]) is int for row in timeline))

    def test_vod_notice_ignores_raw_text_and_duplicate_codes(self):
        socket = MagicMock()
        socket.__enter__.return_value.recv.side_effect = [
            b'[XuperVideo] detail=https://private.invalid/VOD-005\r\n'
            b'XPR_NATIVE_NOTICE {"code":"VOD-002","code":"VOD-005"}\r\n'
            b'XPR_NATIVE_NOTICE {"code":"VOD-005","url":"https://private.invalid"}\r\n',
            b"",
        ]
        console = Console("unused")
        with patch("telemetry.socket.create_connection", return_value=socket):
            console._listen()
        self.assertEqual(console.since(0), [{"kind": "native_notice", "code": "VOD-005"}])

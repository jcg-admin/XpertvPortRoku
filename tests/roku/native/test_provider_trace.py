"""Ejerce la proyección del monitor sin reproducir contenido privado."""
import json
import unittest
from unittest.mock import MagicMock, patch

from monitor import capture_disposition, follow
from telemetry import Console, parse_line


def event(stage, **fields):
    """Simula una línea de la consola sin retener su original."""
    return parse_line("XPR_VOD_TRACE " + json.dumps({"stage": stage, **fields}))


class ProviderTraceTest(unittest.TestCase):
    def test_projects_the_trace_without_identifying_fields(self):
        for stage, accepted in (
            ("detail", {"result": "accepted", "description": True, "synopsis": True,
                        "chosen": "description", "source": "detail",
                        "directory_received": 4, "directory_admitted": 3,
                        "episodes_received": 12, "episodes_admitted": 11}),
            ("season", {"result": "accepted", "received": 12, "admitted": 11}),
            ("cdn", {"http_status": 206, "mime": "mp4"}),
            ("handoff", {"codec": "hevc", "format": "mp4"}),
            ("video", {"state": "playing", "codec": "hevc", "audio_codec": "aac"}),
        ):
            with self.subTest(stage=stage):
                record = event(stage, **accepted, title="fixture-private",
                               url="https://fixture.invalid/token",
                               headers={"Authorization": "private"}, token="fixture-secret")
                self.assertEqual(record, {"kind": "vod_provider_trace", "stage": stage, **accepted})

    def test_rejects_untrusted_enums_and_mismatched_types(self):
        for stage, fields in (
            ("season", {"result": "accepted", "received": 1, "admitted": 3}),
            ("season", {"result": "accepted", "received": True, "admitted": 0}),
            ("detail", {"chosen": "https://fixture.invalid/secret"}),
            ("cdn", {"http_status": "206", "mime": "mp4"}),
            ("cdn", {"http_status": 401, "mime": {"token": "fixture-private"}}),
            ("handoff", {"format": "video/mp4", "codec": "private"}),
            ("video", {"state": ["playing"], "codec": "avc", "audio_codec": "aac"}),
            (["video"], {}),
        ):
            with self.subTest(stage=stage, fields=fields):
                self.assertIsNone(event(stage, **fields))

    def test_rejects_partial_and_duplicate_json(self):
        self.assertIsNone(parse_line('XPR_VOD_TRACE {"stage":"video"'))
        self.assertIsNone(parse_line(
            'XPR_VOD_TRACE {"stage":"cdn","http_status":206,'
            '"http_status":403,"mime":"mp4"}'
        ))

    def test_does_not_adjudicate_playing_as_image_or_sound(self):
        record = event("video", state="playing", codec="unknown", audio_codec="unknown",
                       image=True, sound=True)
        self.assertEqual(record, {"kind": "vod_provider_trace", "stage": "video",
                                  "state": "playing", "codec": "unknown", "audio_codec": "unknown"})

    def test_monitor_keeps_only_safe_stage_chronology(self):
        data = (
            b'XPR_VOD_TRACE {"stage":"season","result":"accepted","received":2,"admitted":1}\r\n'
            b'XPR_VOD_TRACE {"stage":"cdn","http_status":206,"mime":"mp4","title":"fixture-private"}\r\n'
            b'XPR_VOD_TRACE {"stage":"handoff","codec":"avc","format":"mp4","url":"https://fixture.invalid"}\r\n'
            b'XPR_VOD_TRACE {"stage":"video","state":"playing","codec":"avc","audio_codec":"aac","token":"fixture-secret"}\r\n'
        )
        connection = MagicMock()
        connection.__enter__.return_value.recv.side_effect = [data[:79], data[79:], b""]
        console = Console("fixture-no-socket")
        with patch("telemetry.socket.create_connection", return_value=connection), patch(
            "telemetry.time.monotonic", side_effect=[10.1, 10.2, 10.3, 10.4]
        ):
            console._listen()
        now = [10.0]
        report = follow(None, console, "2.0.57", 1, clock=lambda: now[0],
                        sleep=lambda sec: now.__setitem__(0, now[0] + sec),
                        output=lambda *args, **kwargs: None)
        self.assertEqual([row["stage"] for row in report["console_timeline"]],
                         ["season", "cdn", "handoff", "video"])
        self.assertEqual(report["status"], "observed_not_adjudicated")
        self.assertEqual(capture_disposition(report, {
            "console_connected": True, "console_disconnected": True,
        }), ("console_connection_lost", 3))
        for secret in ("fixture-private", "fixture.invalid", "fixture-secret"):
            self.assertNotIn(secret, json.dumps(report))

    def test_separates_hls_initialization_from_observed_fragment_bytes(self):
        cases = (
            {"sample": "hls", "protocol": "hls", "map": "present"},
            {"sample": "hls", "protocol": "hls", "map": "absent"},
            {"sample": "range", "container": "mpegts", "structure": "transport_tables"},
            {"sample": "range", "container": "fmp4", "structure": "fragment_init"},
            {"sample": "range", "container": "fmp4", "structure": "fragment_media"},
            {"sample": "range", "container": "iso_bmff", "structure": "file_type"},
            {"sample": "range", "container": "unknown", "structure": "none"},
        )
        for fields in cases:
            with self.subTest(fields=fields):
                self.assertEqual(event("probe", **fields, url="https://fixture.invalid"),
                                 {"kind": "vod_provider_trace", "stage": "probe", **fields})
        self.assertIsNone(event("probe", sample="hls", protocol="fmp4", map="present"))
        self.assertIsNone(event("probe", sample="range", container="fmp4", structure="file_type"))
        self.assertIsNone(event("probe", sample="range", container=[], structure="file_type"))

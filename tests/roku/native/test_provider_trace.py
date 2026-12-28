"""Ejerce la proyección del monitor sin reproducir contenido privado."""
import json
import unittest

from telemetry import parse_line


def event(stage, **fields):
    """Simula una línea de la consola sin retener su original."""
    return parse_line("XPR_VOD_TRACE " + json.dumps({"stage": stage, **fields}))


class ProviderTraceTest(unittest.TestCase):
    def test_projects_the_trace_without_identifying_fields(self):
        for stage, accepted in (
            ("detail", {"result": "accepted", "description": True, "synopsis": True,
                        "chosen": "description", "source": "detail",
                        "directoryReceived": 4, "directoryAdmitted": 3,
                        "episodesReceived": 12, "episodesAdmitted": 11}),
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

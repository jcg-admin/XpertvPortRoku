"""Controles del protocolo experimental, sin transporte ni dispositivo."""

import unittest

from engine_contract import accepted_result, parse_request


def request():
    return dict(version=1, job_id="case-a", fixture_id="motion-720p",
                output="avc-aac-mp4", audio_ids=["eng", "spa"],
                subtitle_ids=["spa-srt"])


def receipt():
    return dict(version=1, job_id="case-a", state="ready",
                output="avc-aac-mp4", artifact_sha256="b" * 64,
                audio_ids=["spa", "eng"], subtitle_ids=["spa-srt"],
                decoded_video_frames=1800, runtime="linux-emulated")


class EngineContractTests(unittest.TestCase):
    def test_accepts_verified_identity_and_reordered_tracks(self):
        job = parse_request(request())
        self.assertEqual(accepted_result(job, receipt())["decoded_video_frames"], 1800)

    def test_rejects_raw_sources_or_shell_commands(self):
        for key in ("source_url", "command", "headers"):
            with self.subTest(key=key), self.assertRaises(ValueError):
                parse_request(dict(request(), **{key: "fixture-only"}))

    def test_rejects_wrong_job_version_and_too_many_tracks(self):
        for item in (dict(request(), version=True), dict(request(), job_id="../x"),
                     dict(request(), audio_ids=["spa"] * 17)):
            with self.subTest(item=item), self.assertRaises(ValueError):
                parse_request(item)

    def test_rejects_output_of_another_job(self):
        with self.assertRaises(ValueError):
            accepted_result(parse_request(request()), dict(receipt(), job_id="old-job"))

    def test_rejects_queued_state_or_wrong_output(self):
        for item in (dict(receipt(), state="queued"), dict(receipt(), output="hevc")):
            with self.subTest(item=item), self.assertRaises(ValueError):
                accepted_result(parse_request(request()), item)

    def test_does_not_infer_tracks_from_positions(self):
        for item in (dict(receipt(), audio_ids=["eng", "eng"]),
                     dict(receipt(), subtitle_ids=[])):
            with self.subTest(item=item), self.assertRaises(ValueError):
                accepted_result(parse_request(request()), item)

    def test_rejects_non_numeric_or_empty_evidence(self):
        for value in (True, "1800", 0):
            with self.subTest(value=value), self.assertRaises(ValueError):
                accepted_result(parse_request(request()), dict(receipt(), decoded_video_frames=value))

    def test_only_allows_the_generic_linux_evidence_lanes(self):
        with self.assertRaises(ValueError):
            accepted_result(parse_request(request()), dict(receipt(), runtime="roku-physical"))

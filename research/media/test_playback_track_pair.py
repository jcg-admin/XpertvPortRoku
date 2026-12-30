"""Comprueba selecciones independientes de audio y texto en un MKV sintético."""

import json
from pathlib import Path
import shutil
import tempfile
import unittest

from run_synthetic_media_matrix import check_tone
from test_subtitle_conservation import invoke, observe
from track_selection import select_track_maps


class PlaybackTrackPairTest(unittest.TestCase):
    @unittest.skipUnless(shutil.which("ffmpeg") and shutil.which("ffprobe"),
                         "requires installed FFmpeg and FFprobe")
    def test_caption_choice_does_not_override_independent_audio_language(self):
        ffmpeg, probe = shutil.which("ffmpeg"), shutil.which("ffprobe")
        with tempfile.TemporaryDirectory(prefix="xpr-track-pair-") as directory:
            work = Path(directory)
            source, correct, crossed = (work / name for name in ("source.mkv", "correct.mkv", "crossed.mkv"))
            eng, spa = work / "eng.srt", work / "spa.vtt"
            eng.write_text("1\n00:00:00,100 --> 00:00:01,100\nEnglish cue\n\n", encoding="utf-8")
            spa.write_text("WEBVTT\n\n00:00:00.200 --> 00:00:01.400\nMarca española\n\n",
                           encoding="utf-8")
            invoke(ffmpeg, "-f", "lavfi", "-i", "color=s=160x90:r=25:d=2",
                   "-f", "lavfi", "-i", "sine=frequency=440:sample_rate=48000:duration=2",
                   "-f", "lavfi", "-i", "sine=frequency=660:sample_rate=48000:duration=2",
                   "-i", eng, "-i", spa, "-map", "0:v", "-map", "1:a", "-map", "2:a",
                   "-map", "3:s", "-map", "4:s", "-c:v", "libx264", "-threads:v", "2",
                   "-c:a", "aac", "-c:s", "copy", "-metadata:s:a:0", "language=eng",
                   "-metadata:s:a:1", "language=spa", "-metadata:s:s:0", "language=eng",
                   "-metadata:s:s:1", "language=spa", source)
            expected_subtitle = {"spa": observe(probe, source)["spa"]}
            inventory = json.loads(invoke(probe, "-show_streams", "-of", "json", source))["streams"]
            for audio, output in (("eng", correct), ("spa", crossed)):
                audio_map, subtitle_map = select_track_maps(inventory, audio, "spa")
                invoke(ffmpeg, "-copyts", "-i", source, "-map", "0:v:0", "-map",
                       audio_map, "-map", subtitle_map,
                       "-c", "copy", output)
                self.assertEqual(observe(probe, output), expected_subtitle)

            def pcm(path):
                return invoke(ffmpeg, "-ss", "0.5", "-i", path, "-map", "0:a:0", "-t", "1",
                              "-ac", "1", "-ar", "48000", "-f", "s16le", "pipe:1")

            check_tone(pcm(correct), 440)
            wrong_tone = pcm(crossed)
            check_tone(wrong_tone, 660)
            with self.assertRaisesRegex(ValueError, "tone differs"):
                check_tone(wrong_tone, 440)

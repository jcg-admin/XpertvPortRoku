"""Comprueba subtítulos sintéticos vía FFmpeg/FFprobe local, sin render."""
import json
from fractions import Fraction
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


def invoke(tool, *args):
    return subprocess.run([tool, "-v", "error", *args], check=True,
                          capture_output=True, timeout=30).stdout


def observe(probe, path):
    data = json.loads(invoke(
        probe, "-select_streams", "s", "-show_streams", "-show_packets",
        "-show_data_hash", "sha256", "-of", "json", path))
    streams = {}
    tracks = {}
    for stream in data.get("streams", []):
        language = stream.get("tags", {}).get("language")
        if language in tracks:
            raise ValueError("Ambiguous subtitle language")
        streams[stream["index"]] = language, Fraction(stream["time_base"])
        tracks[language] = stream["codec_name"], []
    for packet in data.get("packets", []):
        language, time_base = streams[packet["stream_index"]]
        tracks[language][1].append((int(packet["pts"]) * time_base,
                                    int(packet["duration"]) * time_base,
                                    packet["data_hash"]))
    return tracks


class SubtitleConservationTest(unittest.TestCase):
    @unittest.skipUnless(shutil.which("ffmpeg") and shutil.which("ffprobe"),
                         "requires installed FFmpeg and FFprobe")
    def test_embedded_track_payload_timing_and_language_selection(self):
        with tempfile.TemporaryDirectory() as directory:
            self.replay(Path(directory))

    def replay(self, work):
        ffmpeg, probe = shutil.which("ffmpeg"), shutil.which("ffprobe")
        srt, vtt = work / "english.srt", work / "spanish.vtt"
        srt.write_text("1\n00:00:00,100 --> 00:00:00,800\nEnglish marker\n\n",
                       encoding="utf-8")
        vtt.write_text("WEBVTT\n\n00:00:00.400 --> 00:00:01.500\nMarca en español\n\n",
                       encoding="utf-8")
        source, output = work / "source.mkv", work / "output.mkv"
        invoke(ffmpeg, "-f", "lavfi", "-i", "color=s=160x90:r=25:d=2",
               "-i", srt, "-i", vtt, "-map", "0:v", "-map", "1:s",
               "-map", "2:s", "-c:v", "libx265", "-threads", "2",
               "-x265-params", "pools=none:frame-threads=1:log-level=error",
               "-c:s", "copy", "-metadata:s:s:0", "language=eng",
               "-metadata:s:s:1", "language=spa", source)
        expected = observe(probe, source)
        self.assertEqual(set(expected), {"eng", "spa"})
        self.assertEqual(expected["eng"][0], "subrip")
        self.assertEqual(expected["spa"][0], "webvtt")
        self.assertEqual([cue[:2] for cue in expected["eng"][1]],
                         [(Fraction(1, 10), Fraction(7, 10))])
        self.assertEqual([cue[:2] for cue in expected["spa"][1]],
                         [(Fraction(2, 5), Fraction(11, 10))])
        self.assertNotEqual(expected["spa"][1][0][2], expected["eng"][1][0][2])
        invoke(ffmpeg, "-i", source, "-map", "0", "-c:v", "libx264",
               "-threads", "2", "-c:s", "copy", output)
        self.assertEqual(observe(probe, output), expected)
        selected, wrong = work / "selected.mkv", work / "wrong.mkv"
        for language, path in (("spa", selected), ("eng", wrong)):
            invoke(ffmpeg, "-i", output, "-map", "0:v", "-map",
                   f"0:s:m:language:{language}", "-c", "copy", path)
        self.assertEqual(observe(probe, selected), {"spa": expected["spa"]})
        self.assertEqual(observe(probe, wrong), {"eng": expected["eng"]})
        self.assertNotEqual(observe(probe, wrong), {"spa": expected["spa"]})

        ts = work / "passthrough.ts"
        invoke(ffmpeg, "-i", output, "-map", "0:v", "-map", "0:s",
               "-c", "copy", "-f", "mpegts", ts)
        self.assertEqual(observe(probe, ts), {},
                         "Review TS capability if subtitle streams are now recognized")
        print("SUBTITLES: Matroska PASS; MPEG-TS copy not recognized as subtitles")

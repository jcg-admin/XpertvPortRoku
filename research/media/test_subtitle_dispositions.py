"""Comprueba flags declarados de subtítulos sin atribuir políticas al cliente."""

import json
from pathlib import Path
import shutil
import tempfile
import unittest

from test_subtitle_conservation import invoke, observe


def dispositions(probe, path):
    result = json.loads(invoke(probe, "-select_streams", "s", "-show_streams", "-of", "json", path))
    records = {}
    for stream in result["streams"]:
        language = stream["tags"]["language"]
        if language in records:
            raise ValueError("Ambiguous subtitle language")
        flags = stream["disposition"]
        records[language] = (flags["default"], flags["forced"])
    return records


class SubtitleDispositionsTest(unittest.TestCase):
    @unittest.skipUnless(shutil.which("ffmpeg") and shutil.which("ffprobe"),
                         "requires local FFmpeg and FFprobe")
    def test_reordering_preserves_flags_and_negative_detects_cleared_flag(self):
        ffmpeg, probe = shutil.which("ffmpeg"), shutil.which("ffprobe")
        with tempfile.TemporaryDirectory(prefix="xpr-caption-disposition-") as directory:
            work = Path(directory)
            eng, spa = work / "eng.srt", work / "spa.vtt"
            eng.write_text("1\n00:00:00,100 --> 00:00:00,600\nEnglish fixture\n\n", encoding="utf-8")
            spa.write_text("WEBVTT\n\n00:00:00.200 --> 00:00:00.800\nEspañol de prueba\n\n",
                           encoding="utf-8")
            source, result, stripped = (work / name for name in ("source.mkv", "result.mkv", "stripped.mkv"))
            invoke(ffmpeg, "-f", "lavfi", "-i", "color=s=160x90:r=25:d=1", "-i", eng, "-i", spa,
                   "-map", "0:v", "-map", "1:s", "-map", "2:s", "-c:v", "libx265",
                   "-x265-params", "pools=none:frame-threads=1:log-level=error", "-c:s", "copy",
                   "-metadata:s:s:0", "language=eng", "-metadata:s:s:1", "language=spa",
                   "-disposition:s:0", "default", "-disposition:s:1", "forced", source)
            expected = {"eng": (1, 0), "spa": (0, 1)}
            self.assertEqual(dispositions(probe, source), expected)
            invoke(ffmpeg, "-i", source, "-map", "0:v", "-map", "0:s:1", "-map", "0:s:0",
                   "-c:v", "libx264", "-threads", "2", "-c:s", "copy", result)
            self.assertEqual(dispositions(probe, result), expected)
            invoke(ffmpeg, "-i", result, "-map", "0", "-c", "copy",
                   "-disposition:s:0", "0", stripped)
            self.assertEqual(observe(probe, stripped), observe(probe, result))
            self.assertEqual(dispositions(probe, stripped), {"eng": (1, 0), "spa": (0, 0)})

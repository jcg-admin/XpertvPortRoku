"""Verifica la cadencia del AVC declarado por el Bridge con archivos locales."""
import argparse
from fractions import Fraction
import json
from pathlib import Path
from tempfile import TemporaryDirectory

from replay_media import run, software_arguments


def inspect(ffprobe: str, media: Path) -> dict:
    """Lee marcas de tiempo y parámetros sin reproducir el producto."""
    query = "stream=codec_type,codec_name,profile,level,r_frame_rate,width,height,channels,start_time,duration"
    data = json.loads(run(ffprobe, "-v", "error", "-show_entries", query, "-of", "json", media))
    return {track["codec_type"]: track for track in data["streams"]}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sdk", type=Path)
    parser.add_argument("ffmpeg", type=Path)
    parser.add_argument("ffprobe", type=Path)
    parser.add_argument("phase", choices=("red", "green"))
    options = parser.parse_args()
    ffmpeg, ffprobe = str(options.ffmpeg.resolve(strict=True)), str(options.ffprobe.resolve(strict=True))
    with TemporaryDirectory(prefix="xpr-bridge-cadence-") as temporary:
        work = Path(temporary)
        arguments = software_arguments(options.sdk, work)
        for rate in ["60", "30000/1001", "25", "24000/1001"]:
            folder = work / rate.replace("/", "_")
            folder.mkdir()
            source = folder / "source.mkv"
            run(ffmpeg, "-nostdin", "-v", "error", "-f", "lavfi", "-i",
                f"color=c=blue:s=1920x1080:r={rate}", "-f", "lavfi", "-i",
                "sine=frequency=660:sample_rate=48000", "-t", "1.2",
                "-c:v", "ffv1", "-c:a", "pcm_s16le", source)
            run(ffmpeg, "-nostdin", "-v", "error", "-xerror", "-i", source,
                *arguments, "-hls_segment_filename", folder / "seg_%05d.ts",
                folder / "index.m3u8")
            output = inspect(ffprobe, folder / "seg_00000.ts")
            video, audio = output["video"], output["audio"]
            observed_rate = Fraction(video["r_frame_rate"])
            bounded = observed_rate == min(Fraction(rate), Fraction(30))
            mb_per_second = ((video["width"] + 15) // 16 * ((video["height"] + 15) // 16)
                             * observed_rate)
            passed = bounded and mb_per_second <= 245760
            print(f"{'PASS' if passed else 'FAIL'} {rate} → {observed_rate}; MB/s={mb_per_second}")
            assert passed == (options.phase == "green" or rate != "60")
            assert (video["codec_name"], video["profile"], video["level"]) == ("h264", "High", 41)
            assert (audio["codec_name"], audio["channels"]) == ("aac", 2)
            video_duration, audio_duration = Fraction(video["duration"]), Fraction(audio["duration"])
            start_gap = Fraction(video["start_time"]) - Fraction(audio["start_time"])
            assert abs(video_duration - Fraction("1.2")) <= Fraction(1, 15)
            assert abs(audio_duration - Fraction("1.2")) <= Fraction(1, 15)
            assert abs(start_gap) <= Fraction(1, 15)
            print(f"PASS AVC/AAC timing; video={video_duration}; audio={audio_duration}; gap={start_gap}")


if __name__ == "__main__":
    main()

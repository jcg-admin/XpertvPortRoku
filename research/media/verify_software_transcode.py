"""Mide HEVC a AVC por software en Linux con video generado en el ensayo."""

import argparse
from fractions import Fraction
import hashlib
import json
from pathlib import Path
import platform
import shutil
import subprocess
import tempfile
import time


def validate_conversion(source, output):
    """Exige el códec, geometría, reloj y conteo de cuadros esperados."""
    for streams, codec in ((source, "hevc"), (output, "h264")):
        if len(streams) != 1 or streams[0].get("codec_type") != "video":
            raise ValueError("Expected one video-only stream")
        video = streams[0]
        if video.get("codec_name") != codec:
            raise ValueError(f"Expected codec {codec}")
        if (video["width"], video["height"]) != (1280, 720):
            raise ValueError("Expected 1280x720 video")
        if Fraction(video["avg_frame_rate"]) != 30:
            raise ValueError("Expected a 30 FPS timeline")
        if Fraction(video["start_time"]) != 0 or Fraction(video["duration"]) != 60:
            raise ValueError("Expected a 60-second timeline starting at zero")
        if int(video["nb_read_frames"]) != 1800:
            raise ValueError("Expected 1800 decoded frames")
    return 1800


def invoke(binary, *arguments):
    """Ejecuta herramientas del anfitrión sin shell y con plazo acotado."""
    result = subprocess.run([binary, *arguments], check=True, stdin=subprocess.DEVNULL,
                            capture_output=True, timeout=180)
    return result.stdout


def read_streams(ffprobe, file):
    return json.loads(invoke(ffprobe, "-v", "error", "-count_frames",
                             "-show_streams", "-of", "json", str(file)))["streams"]


def sha256_file(file):
    with file.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def run_benchmark():
    """No consume entradas del proveedor ni instala binarios en el dispositivo."""
    ffmpeg = shutil.which("ffmpeg")
    ffprobe = shutil.which("ffprobe")
    if platform.system() != "Linux" or not ffmpeg or not ffprobe:
        raise SystemExit("Expected trusted FFmpeg/FFprobe installed on a Linux host")
    with tempfile.TemporaryDirectory(prefix="xpr-host-encoder-") as work:
        source = Path(work, "generated-hevc.mp4")
        output = Path(work, "converted-avc.mp4")
        common = ("-nostdin", "-v", "error", "-xerror")
        invoke(ffmpeg, *common, "-f", "lavfi", "-i", "testsrc2=size=1280x720:rate=30",
               "-frames:v", "1800", "-an", "-c:v", "libx265", "-preset", "ultrafast",
               "-x265-params", "pools=2:frame-threads=2:log-level=error",
               "-pix_fmt", "yuv420p", str(source))
        source_streams = read_streams(ffprobe, source)
        started = time.monotonic()
        invoke(ffmpeg, *common, "-threads", "2", "-i", str(source), "-map", "0:v:0",
               "-an", "-sn", "-fps_mode", "passthrough", "-c:v", "libx264", "-preset",
               "ultrafast", "-threads", "2", "-pix_fmt", "yuv420p", str(output))
        elapsed = time.monotonic() - started
        frames = validate_conversion(source_streams, read_streams(ffprobe, output))
        invoke(ffmpeg, *common, "-threads", "2", "-i", str(output), "-f", "null", "-")
        return dict(scope="linux_software_video_only", systems=dict(
                        os=platform.system(), arch=platform.machine(),
                        ffmpeg=invoke(ffmpeg, "-version").decode().splitlines()[0],
                        ffprobe=invoke(ffprobe, "-version").decode().splitlines()[0]),
                    input_codec="hevc", output_codec="h264", encoder="libx264",
                    encoder_preset="ultrafast", threads=2, frames=frames,
                    media_seconds=60, resolution=[1280, 720], source_fps=30,
                    wall_seconds=round(elapsed, 3), speed_ratio=round(60 / elapsed, 3),
                    processing_fps=round(frames / elapsed, 3),
                    source_sha256=sha256_file(source), output_sha256=sha256_file(output),
                    output_decode="PASS", hardware="NOT_RUN", physical_roku="NOT_RUN",
                    audio="NOT_RUN", subtitles="NOT_RUN", audio_video_sync="NOT_RUN")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--evidence", type=Path, required=True)
    args = parser.parse_args()
    with args.evidence.open("x", encoding="utf-8", newline="\n") as stream:
        json.dump(run_benchmark(), stream, indent=2, sort_keys=True)
        stream.write("\n")


if __name__ == "__main__":
    main()

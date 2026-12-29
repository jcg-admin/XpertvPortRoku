"""Ejecuta un fixture visual con FFmpeg para Linux ARM en QEMU usuario."""

import argparse
from dataclasses import dataclass
from fractions import Fraction
import json
import math
import os
from pathlib import Path
import subprocess
import tempfile
import time

from verify_software_transcode import sha256_file


@dataclass(frozen=True)
class Fixture:
    """Geometría y reloj inmutables del video sintético."""

    width: int
    height: int
    fps: int
    seconds: int

    @property
    def frames(self):
        return self.fps * self.seconds


SMOKE = Fixture(160, 90, 30, 2)
SUSTAINED = Fixture(854, 480, 30, 60)


def run(*command):
    result = subprocess.run(command, check=True, stdin=subprocess.DEVNULL,
                            capture_output=True, timeout=360,
                            env={**os.environ, "LC_ALL": "C"})
    if result.stderr:
        raise ValueError(f"Unexpected stderr from {Path(command[0]).name}")
    return result.stdout


def parse_usage(observation):
    user, system, memory = observation.split()
    user_cpu, system_cpu, rss = float(user), float(system), int(memory)
    if any(not math.isfinite(seconds) or seconds < 0
           for seconds in (user_cpu, system_cpu)) or rss <= 0:
        raise ValueError("Invalid host accounting for emulator process")
    return dict(user_cpu_seconds=user_cpu, system_cpu_seconds=system_cpu,
                max_rss_kib=rss)


def validate_video(streams, fixture, codec):
    if len(streams) != 1 or streams[0].get("codec_type") != "video":
        raise ValueError("Expected a video-only fixture")
    video = streams[0]
    if video["codec_name"] != codec:
        raise ValueError(f"Expected {codec} video")
    if (video["width"], video["height"]) != (fixture.width, fixture.height):
        raise ValueError("Unexpected fixture geometry")
    if (int(video["nb_read_frames"]) != fixture.frames
            or Fraction(video["avg_frame_rate"]) != fixture.fps
            or Fraction(video["start_time"]) != 0
            or Fraction(video["duration"]) != fixture.seconds):
        raise ValueError("Unexpected decoded frame count or presentation timeline")
    return fixture.frames


def inspect(path, fixture, codec):
    streams = json.loads(run("ffprobe", "-v", "error", "-count_frames",
                             "-show_streams", "-of", "json", str(path)))["streams"]
    validate_video(streams, fixture, codec)


def verify(root, build, trip, fixture=SMOKE, time_tool=None):
    emulation = {"arm-linux-gnueabihf": "qemu-arm", "aarch64-linux-gnu": "qemu-aarch64"}
    launcher = [str(root / "usr/bin" / emulation[trip]), "-L", str(root / "usr" / trip),
                str(build / "ffmpeg/ffmpeg")]
    with tempfile.TemporaryDirectory(prefix="xpr-qemu-media-") as work:
        source = Path(work, "fixture-hevc.mp4")
        output = Path(work, "converted-avc.mp4")
        run("ffmpeg", "-nostdin", "-v", "error", "-xerror", "-f", "lavfi", "-i",
            f"testsrc2=size={fixture.width}x{fixture.height}:rate={fixture.fps}",
            "-frames:v", str(fixture.frames), "-an", "-c:v", "libx265",
            "-preset", "ultrafast", "-x265-params", "pools=none:frame-threads=1:log-level=error",
            "-pix_fmt", "yuv420p", str(source))
        inspect(source, fixture, "hevc")
        usage_path = Path(work, "host-usage.txt")
        meter = ([str(time_tool), "-f", "%U %S %M", "-o", str(usage_path), "--"]
                 if time_tool is not None else [])
        version = run(*launcher, "-version").decode().splitlines()[0]
        started = time.monotonic()
        run(*meter, *launcher, "-nostdin", "-v", "error", "-xerror", "-threads", "1", "-i",
            str(source), "-map", "0:v:0", "-an", "-sn", "-fps_mode", "passthrough",
            "-c:v", "libx264", "-preset", "ultrafast", "-threads", "1", str(output))
        elapsed = time.monotonic() - started
        inspect(output, fixture, "h264")
        run("ffmpeg", "-nostdin", "-v", "error", "-xerror", "-threads", "1",
            "-i", str(output), "-f", "null", "-")
        usage = (parse_usage(usage_path.read_text(encoding="ascii"))
                 if time_tool is not None else "NOT_RUN")
        return dict(target=trip, emulator=emulation[trip], ffmpeg=version,
                    scope="generic_linux_user_emulation", input="hevc", output="h264",
                    decoded_frames=fixture.frames, resolution=[fixture.width, fixture.height],
                    source_fps=fixture.fps, media_seconds=fixture.seconds,
                    emulated_wall_seconds=round(elapsed, 4),
                    emulated_processing_fps=round(fixture.frames / elapsed, 3),
                    host_usage=usage, input_sha256=sha256_file(source),
                    output_sha256=sha256_file(output), output_decode="PASS",
                    audio="NOT_RUN", subtitles="NOT_RUN", physical_arm="NOT_RUN",
                    hardware_encoder="NOT_RUN", physical_roku="NOT_RUN")

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("build", type=Path)
    parser.add_argument("target", choices=("arm-linux-gnueabihf", "aarch64-linux-gnu"))
    parser.add_argument("--preset", choices=("smoke", "sustained"), default="smoke")
    parser.add_argument("--time-tool", type=Path, help="Verified GNU time executable")
    args = parser.parse_args()
    fixture = SUSTAINED if args.preset == "sustained" else SMOKE
    print(json.dumps(verify(args.root.resolve(), args.build.resolve(), args.target,
                            fixture, args.time_tool.resolve() if args.time_tool else None),
                     indent=2, sort_keys=True))


if __name__ == "__main__":
    main()

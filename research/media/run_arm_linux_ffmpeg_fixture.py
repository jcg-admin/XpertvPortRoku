"""Ejecuta un fixture visual corto con FFmpeg para Linux ARM en QEMU usuario."""

import argparse
from fractions import Fraction
import json
from pathlib import Path
import subprocess
import tempfile
import time

from verify_software_transcode import sha256_file


def run(*command):
    result = subprocess.run(command, check=True, stdin=subprocess.DEVNULL,
                            capture_output=True, timeout=120)
    return result.stdout


def inspect(path):
    streams = json.loads(run("ffprobe", "-v", "error", "-count_frames",
                             "-show_streams", "-of", "json", str(path)))["streams"]
    if len(streams) != 1:
        raise ValueError("Expected a video-only fixture")
    stream = streams[0]
    if (stream["codec_type"], stream["width"], stream["height"]) != ("video", 160, 90):
        raise ValueError("Unexpected fixture geometry")
    if (int(stream["nb_read_frames"]) != 60 or
            Fraction(stream["avg_frame_rate"]) != 30 or
            Fraction(stream["duration"]) != 2):
        raise ValueError("Expected 60 decoded frames at 30 FPS")
    return stream["codec_name"]


def verify(root, build, trip):
    emulation = {"arm-linux-gnueabihf": "qemu-arm", "aarch64-linux-gnu": "qemu-aarch64"}
    launcher = [str(root / "usr/bin" / emulation[trip]), "-L", str(root / "usr" / trip),
                str(build / "ffmpeg/ffmpeg")]
    with tempfile.TemporaryDirectory(prefix="xpr-qemu-media-") as work:
        source = Path(work, "fixture-hevc.mp4")
        output = Path(work, "converted-avc.mp4")
        run("ffmpeg", "-nostdin", "-v", "error", "-xerror", "-f", "lavfi", "-i",
            "testsrc2=size=160x90:rate=30", "-frames:v", "60", "-an", "-c:v", "libx265",
            "-preset", "ultrafast", "-x265-params", "pools=none:frame-threads=1:log-level=error",
            "-pix_fmt", "yuv420p", str(source))
        if inspect(source) != "hevc":
            raise ValueError("Expected generated HEVC input")
        version = run(*launcher, "-version").decode().splitlines()[0]
        started = time.monotonic()
        run(*launcher, "-nostdin", "-v", "error", "-xerror", "-threads", "1", "-i",
            str(source), "-map", "0:v:0", "-an", "-sn", "-fps_mode", "passthrough",
            "-c:v", "libx264", "-preset", "ultrafast", "-threads", "1", str(output))
        elapsed = time.monotonic() - started
        if inspect(output) != "h264":
            raise ValueError("Expected AVC output from the emulated executable")
        return dict(target=trip, emulator=emulation[trip], ffmpeg=version,
                    scope="generic_linux_user_emulation", input="hevc", output="h264",
                    decoded_frames=60, resolution=[160, 90], media_seconds=2,
                    emulated_wall_seconds=round(elapsed, 4), output_sha256=sha256_file(output),
                    audio="NOT_RUN", subtitles="NOT_RUN", physical_arm="NOT_RUN",
                    hardware_encoder="NOT_RUN", physical_roku="NOT_RUN")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("build", type=Path)
    parser.add_argument("target", choices=("arm-linux-gnueabihf", "aarch64-linux-gnu"))
    args = parser.parse_args()
    print(json.dumps(verify(args.root.resolve(), args.build.resolve(), args.target),
                     indent=2, sort_keys=True))


if __name__ == "__main__":
    main()

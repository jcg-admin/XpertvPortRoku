"""Ejecuta una prueba larga optativa con video y tonos sintéticos en Linux."""

import argparse
import json
from pathlib import Path
import platform
import shutil
import tempfile

from run_synthetic_media_matrix import conversion, invoke

CASE = (854, 480, 30, "yuv420p")
MIN_FREE_BYTES = 1536 * 1024 * 1024


def options(argv=None):
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--seconds", type=int, choices=(300, 600), required=True)
    cli.add_argument("--scratch-root", type=Path, default=Path(tempfile.gettempdir()))
    return cli.parse_args(argv)


def require_space(root):
    """Aplica un piso conservador; no reserva espacio en un volumen compartido."""
    if not root.is_dir() or shutil.disk_usage(root).free < MIN_FREE_BYTES:
        raise ValueError("Expected a scratch directory with at least 1.5 GiB free scratch space")


def main():
    args = options()
    ffmpeg, ffprobe = shutil.which("ffmpeg"), shutil.which("ffprobe")
    if platform.system() != "Linux" or not ffmpeg or not ffprobe:
        raise SystemExit("Expected a Linux host with FFmpeg and FFprobe available")
    require_space(args.scratch_root)
    with tempfile.TemporaryDirectory(prefix="xpr-long-media-", dir=args.scratch_root) as directory:
        row = conversion(ffmpeg, ffprobe, CASE, args.seconds, Path(directory))
    print(json.dumps(dict(scope="generic_linux_software", architecture=platform.machine(),
                          ffmpeg=invoke(ffmpeg, "-version").decode().splitlines()[0],
                          emulation="NOT_RUN", physical_playback="NOT_RUN",
                          audio_sync="NOT_RUN", subtitle_rendering="NOT_RUN",
                          cases=[row]), indent=2))


if __name__ == "__main__":
    main()

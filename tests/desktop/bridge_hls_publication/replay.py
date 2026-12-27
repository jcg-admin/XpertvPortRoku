"""Observa la publicación de un segmento sintético con los argumentos Bridge."""

import ctypes
import os
from pathlib import Path
import shutil
import struct
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / ".agents/tools"))
from audio import current_arguments  # noqa: E402

CREATE = 0x100
CLOSE_WRITE = 0x08
MOVED_TO = 0x80
FIRST_SEGMENT = "seg_00000.ts"
WATCHED_EVENTS = CREATE | CLOSE_WRITE | MOVED_TO
EVENT = struct.Struct("iIII")


def filesystem_events(ffmpeg, folder, arguments):
    """Registra el orden real del sistema de archivos, sin sondeo por tiempo."""
    libc = ctypes.CDLL(None, use_errno=True)
    initialize = libc.inotify_init1
    initialize.argtypes = [ctypes.c_int]
    add_watch = libc.inotify_add_watch
    add_watch.argtypes = [ctypes.c_int, ctypes.c_char_p, ctypes.c_uint32]
    fd = initialize(os.O_NONBLOCK | os.O_CLOEXEC)
    if fd < 0:
        raise OSError(ctypes.get_errno(), "inotify_init1")
    try:
        if add_watch(fd, os.fsencode(folder), WATCHED_EVENTS) < 0:
            raise OSError(ctypes.get_errno(), "inotify_add_watch")
        subprocess.run([ffmpeg, "-hide_banner", "-loglevel", "error",
                        "-i", "input.ts", *arguments], cwd=folder, check=True, timeout=25)
        seen = []
        while True:
            try:
                events = os.read(fd, 65536)
            except BlockingIOError:
                break
            cursor = 0
            while cursor < len(events):
                _, mask, _, size = EVENT.unpack_from(events, cursor)
                cursor += EVENT.size
                name = os.fsdecode(events[cursor:cursor + size].split(b"\x00", 1)[0])
                cursor += size
                if name in (FIRST_SEGMENT, FIRST_SEGMENT + ".tmp"):
                    seen.append((name, mask & WATCHED_EVENTS))
        return seen
    finally:
        os.close(fd)


def main():
    if sys.platform != "linux":
        print("NOT_RUN: the filesystem observation requires Linux inotify")
        return 77
    ffmpeg = shutil.which("ffmpeg")
    if ffmpeg is None:
        raise SystemExit("Set PATH to a verified FFmpeg installation")
    with tempfile.TemporaryDirectory(prefix="xpr-hls-publication-") as work:
        folder = Path(work)
        subprocess.run([ffmpeg, "-hide_banner", "-loglevel", "error", "-f", "lavfi",
                        "-i", "testsrc2=size=320x180:rate=24", "-t", "1", "-an",
                        "-threads", "1", "-c:v", "libx264", "-preset", "ultrafast",
                        "-f", "mpegts", "input.ts"], cwd=folder, check=True, timeout=25)
        bridge = ROOT / "xupertv-desktop/bridge/XuperTvBridge.cs"
        options = current_arguments(bridge, folder)
        seen = filesystem_events(ffmpeg, folder, options)
        print("Observed:", seen)
        temporary = FIRST_SEGMENT + ".tmp"
        expected = [(temporary, CREATE), (temporary, CLOSE_WRITE), (FIRST_SEGMENT, MOVED_TO)]
        if seen != expected:
            raise AssertionError("Final segment became visible without a closed staging file")
        playlist_entries = (folder / "index.m3u8").read_text(encoding="utf-8").splitlines()
        if (folder / FIRST_SEGMENT).stat().st_size <= 2048 or FIRST_SEGMENT not in playlist_entries:
            raise AssertionError("Published fixture lacks the first segment")
        print("PASS Bridge producer publishes the final name after staging closes")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

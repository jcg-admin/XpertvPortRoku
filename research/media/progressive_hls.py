"""Caracteriza segmentos HLS cerrados de FFmpeg, sólo en Linux local."""

import argparse
from dataclasses import dataclass
from fractions import Fraction
import hashlib
import json
import os
from pathlib import Path
import platform
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory
import time

from aac_timeline import AAC_FRAME_TICKS, check_aac_timeline
from run_synthetic_media_matrix import (
    check_display_aspect, check_observed_aac_segments, check_segments, check_timeline,
    check_video_shape, invoke, observe_segment_aac,
)


MAX_MANIFEST_BYTES = 64 * 1024
MAX_SEGMENT_BYTES = 8 * 1024 * 1024
CLOCK_LIMIT = 20


@dataclass(frozen=True)
class PublishedSegment:
    path: Path
    duration: Fraction
    sha256: str


@dataclass(frozen=True)
class ManifestSnapshot:
    segments: tuple[PublishedSegment, ...]
    ended: bool
    sha256: str

    def rows(self):
        return [(segment.path, segment.duration) for segment in self.segments]


def read_manifest_snapshot(root):
    """Reconoce segmentos cerrados y conserva identidad de sus bytes."""
    playlist = root / "fixture.m3u8"
    if playlist.is_symlink():
        raise ValueError("Unexpected manifest identity")
    if not playlist.exists():
        return None
    if not playlist.is_file():
        raise ValueError("Unexpected manifest identity")
    with playlist.open("rb") as stream:
        content = stream.read(MAX_MANIFEST_BYTES + 1)
    if len(content) > MAX_MANIFEST_BYTES:
        raise ValueError("Oversized fixture manifest")
    lines = content.decode("ascii").splitlines()
    if not lines or lines[0] != "#EXTM3U" or "#EXT-X-MEDIA-SEQUENCE:0" not in lines:
        raise ValueError("Unexpected manifest identity or sequence")
    segments = []
    pending = None
    ended = False
    for line in lines[1:]:
        if not line:
            continue
        if ended:
            raise ValueError("Unexpected segment after endlist")
        if line.startswith("#EXTINF:"):
            if pending is not None:
                raise ValueError("incomplete segment")
            try:
                pending = Fraction(line.removeprefix("#EXTINF:").split(",", 1)[0])
            except (ValueError, ZeroDivisionError) as error:
                raise ValueError("Invalid segment duration") from error
            if not 0 < pending <= 3:
                raise ValueError("Invalid segment duration")
        elif line.startswith("#"):
            if line == "#EXT-X-ENDLIST":
                if pending is not None:
                    raise ValueError("incomplete segment at endlist")
                ended = True
            elif (line not in ("#EXT-X-MEDIA-SEQUENCE:0", "#EXT-X-INDEPENDENT-SEGMENTS")
                  and not re.fullmatch(r"#EXT-X-(VERSION|TARGETDURATION):[0-9]+", line)):
                # No admite cifrado, init remoto ni otros perfiles de HLS.
                raise ValueError("Unsupported fixture tag")
        else:
            expected = f"segment-{len(segments):03d}.ts"
            if line != expected:
                raise ValueError("Unexpected segment identity")
            if pending is None:
                raise ValueError("incomplete segment duration")
            path = root / line
            if path.is_symlink() or not path.is_file():
                raise ValueError("missing completed segment")
            size = path.stat().st_size
            if not 188 <= size <= MAX_SEGMENT_BYTES or size % 188:
                raise ValueError("Invalid TS packet inventory")
            digest = hashlib.sha256()
            observed_size = 0
            with path.open("rb") as stream:
                while packet := stream.read(188):
                    if len(packet) != 188 or packet[0] != 0x47:
                        raise ValueError("Invalid TS packet sync")
                    observed_size += len(packet)
                    if observed_size > size:
                        raise ValueError("Changed TS packet inventory")
                    digest.update(packet)
            if observed_size != size:
                raise ValueError("Changed TS packet inventory")
            segments.append(PublishedSegment(path, pending, digest.hexdigest()))
            pending = None
    if pending is not None:
        raise ValueError("incomplete segment entry")
    return ManifestSnapshot(tuple(segments), ended, hashlib.sha256(content).hexdigest())


def completed_segments(root):
    """Reconoce únicamente segmentos numerados que el muxer publicó cerrados."""
    snapshot = read_manifest_snapshot(root)
    return snapshot.rows() if snapshot is not None else []


class PublicationHistory:
    """Exige publicaciones acumulativas de un mismo intento local."""

    def __init__(self, root):
        self.root = root
        self.previous = None

    @property
    def ended(self):
        return self.previous is not None and self.previous.ended

    def observe(self):
        snapshot = read_manifest_snapshot(self.root)
        previous = self.previous
        if snapshot is None:
            if previous is not None:
                raise ValueError("Published manifest disappeared")
            return []
        if previous is not None:
            if previous.ended and snapshot != previous:
                raise ValueError("Changed completed manifest")
            if snapshot.segments[:len(previous.segments)] != previous.segments:
                raise ValueError("Changed published prefix")
        self.previous = snapshot
        return snapshot.rows()


def make_source(ffmpeg, source):
    invoke(ffmpeg, "-nostdin", "-v", "error", "-xerror", "-f", "lavfi", "-i",
           "testsrc2=size=320x180:rate=30:duration=6", "-f", "lavfi", "-i",
           "sine=frequency=440:sample_rate=48000:duration=6", "-f", "lavfi", "-i",
           "sine=frequency=660:sample_rate=48000:duration=6",
           "-map", "0:v", "-map", "1:a", "-map", "2:a",
           "-c:v", "libx265", "-preset", "ultrafast", "-pix_fmt", "yuv420p10le",
           "-x265-params", "pools=2:frame-threads=2:log-level=error",
           "-c:a", "aac", "-metadata:s:a:0", "language=eng",
           "-metadata:s:a:1", "language=spa", source)


def stop_owned(process):
    """Reúne únicamente el proceso Popen propio antes de liberar recursos."""
    if process.poll() is None:
        process.terminate()
    try:
        process.wait(timeout=3)
    except subprocess.TimeoutExpired:
        process.kill()
        process.wait(timeout=3)
    try:
        os.waitpid(process.pid, os.WNOHANG)
    except ChildProcessError:
        return
    raise ValueError("Owned process was not reaped")


def observe_segment_video(ffprobe, path):
    """Comprueba el formato y los cuadros decodificados de un segmento."""
    observed = json.loads(invoke(
        ffprobe, "-v", "error", "-select_streams", "v:0", "-show_streams",
        "-show_frames", "-show_entries",
        "frame=best_effort_timestamp_time:"
        "stream=codec_name,width,height,pix_fmt,sample_aspect_ratio",
        "-of", "json", path))
    if [stream["codec_name"] for stream in observed["streams"]] != ["h264"]:
        raise ValueError("Expected effective AVC segment")
    check_video_shape(observed["streams"][0], 160, 90, "yuv420p")
    check_display_aspect(observed["streams"][0], Fraction(16, 9))
    frames = [frame["best_effort_timestamp_time"] for frame in observed["frames"]]
    return path.name, frames


def check_manifest_duration(advertised, frames, rate):
    """Coteja EXTINF del fixture CFR con su intervalo de cuadros completo."""
    interval = Fraction(len(frames), rate)
    # FFmpeg representa EXTINF con seis posiciones decimales.
    if abs(advertised - interval) > Fraction(1, 1_000_000):
        raise ValueError("Inconsistent manifest duration")


def verify_first_segment(ffprobe, path, advertised):
    """No declara disponibilidad por un nombre o tamaño sin decodificarlo."""
    _, frames = observe_segment_video(ffprobe, path)
    check_timeline(frames, 30, 60)
    check_manifest_duration(advertised, frames, 30)
    audio = observe_segment_aac(ffprobe, path)
    if {language for _, language in audio} != {"eng", "spa"} or not all(audio.values()):
        raise ValueError("Expected two decoded AAC tracks in first segment")
    # Acreditar continuidad antes de publicar listo, incluso si se cancela.
    residual = check_aac_timeline([audio], set(audio), clock_tolerance=90)
    # El fixture de 30 FPS y AAC a 48 kHz tiene límites compartidos.
    # Una pista no vacía y continua puede terminar antes que el video.
    video_start = Fraction(frames[0]) * 90_000
    video_end = (Fraction(frames[-1]) + Fraction(1, 30)) * 90_000
    for identity, timestamps in audio.items():
        # 25 ms cubre una unidad AAC y el redondeo de un extremo faltante.
        # El solape previo o posterior no equivale a ausencia de audio;
        # este criterio de cobertura tampoco acredita sincronía perceptual.
        if (timestamps[0] - video_start > 2250
                or video_end - (timestamps[-1] + AAC_FRAME_TICKS) > 2250):
            raise ValueError(f"{identity}: inconsistent AAC boundary")
    return residual


def verify_segments(ffprobe, published):
    video = [observe_segment_video(ffprobe, path) for path, _ in published]
    audio = [observe_segment_aac(ffprobe, path) for path, _ in published]
    check_segments(video, 30, 3, 6)
    for (_, advertised), (_, frames) in zip(published, video):
        check_manifest_duration(advertised, frames, 30)
    return check_observed_aac_segments(audio)


def run_fixture(ffmpeg, ffprobe, scratch, *, cancel):
    with TemporaryDirectory(prefix="xpr-progressive-hls-", dir=scratch) as directory:
        root = Path(directory)
        source = root / "source.mkv"
        make_source(ffmpeg, source)
        history = PublicationHistory(root)
        started = time.monotonic()
        with (root / "benchmark.txt").open("wb") as benchmark:
            process = subprocess.Popen(
                [ffmpeg, "-nostdin", "-v", "info", "-nostats", "-benchmark", "-xerror",
                 "-threads", "2", "-filter_threads", "1", "-re", "-i", str(source),
                 "-map", "0:v", "-map", "0:a", "-vf", "scale=160:90:flags=bilinear",
                 "-c:v", "libx264", "-preset", "ultrafast", "-threads:v", "2",
                 "-pix_fmt", "yuv420p", "-fps_mode", "passthrough",
                 "-g", "60", "-sc_threshold", "0",
                 "-c:a", "copy", "-f", "hls", "-hls_time", "2", "-hls_list_size", "0",
                 "-hls_flags", "temp_file+independent_segments",
                 "-hls_segment_filename", str(root / "segment-%03d.ts"),
                 str(root / "fixture.m3u8")],
                stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=benchmark)
            first_ready = None
            first_audio_residual = None
            try:
                while time.monotonic() - started < CLOCK_LIMIT:
                    if process.poll() is not None:
                        break
                    published = history.observe()
                    if published and first_ready is None:
                        first_audio_residual = verify_first_segment(ffprobe, *published[0])
                        if process.poll() is not None:
                            raise ValueError("First segment was not observed during production")
                        first_ready = time.monotonic() - started
                        if cancel:
                            stop_owned(process)
                            break
                    time.sleep(0.05)
                else:
                    raise ValueError("Progressive fixture timed out")
                if first_ready is None:
                    raise ValueError("No completed segment before producer exit")
                finished = time.monotonic() - started
                if not cancel and process.returncode != 0:
                    raise ValueError("Producer failed before completing the fixture")
            finally:
                stop_owned(process)
        row = dict(first_segment_seconds=round(first_ready, 4),
                   producer_seconds=round(finished, 4),
                   first_segment_before_exit=True, first_segment_decoded_frames=60,
                   first_segment_decoded_audio_tracks=2,
                   first_segment_aac_residual_ticks=first_audio_residual, process_reaped=True)
        if not cancel:
            published = history.observe()
            if not history.ended:
                raise ValueError("Expected completed finite playlist")
            residual = verify_segments(ffprobe, published)
            report = (root / "benchmark.txt").read_text()
            cpu = re.search(r"utime=([0-9.]+)s stime=([0-9.]+)s", report)
            rss = re.search(r"maxrss=(\d+)\s*(?:KiB|kB)", report)
            if not cpu or not rss:
                raise ValueError("Expected producer benchmark")
            row.update(frames=180, segments=3, aac_residual_ticks=residual,
                       producer_cpu_seconds=sum(map(float, cpu.groups())),
                       producer_peak_rss_kib=int(rss[1]))
    row["workspace_released"] = not root.exists()
    if not row["workspace_released"]:
        raise ValueError("Own workspace not released")
    return row


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--scratch-root", type=Path)
    args = parser.parse_args()
    if platform.system() != "Linux" or not shutil.which("ffmpeg") or not shutil.which("ffprobe"):
        parser.error("Expected Linux and local FFmpeg/FFprobe")
    result = {
        "scope": "paced_local_linux_fixture", "architecture": platform.machine(),
        "complete": run_fixture("ffmpeg", "ffprobe", args.scratch_root, cancel=False),
        "cancel": run_fixture("ffmpeg", "ffprobe", args.scratch_root, cancel=True),
        "client_playback": "NOT_RUN", "hardware": "NOT_RUN", "roku": "NOT_RUN",
    }
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()

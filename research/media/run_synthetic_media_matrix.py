"""Mide conversiones sintéticas en Linux, sin fuentes externas ni dispositivos."""

import argparse
from fractions import Fraction
import json
from pathlib import Path
import platform
import re
import shutil
from struct import iter_unpack
import subprocess
import tempfile
import time


CASES = tuple(
    (width, height, fps, pixel)
    for width, height in ((854, 480), (1280, 720), (1920, 1080))
    for fps in (30, 60) for pixel in ("yuv420p", "yuv420p10le")
)


from aac_timeline import check_aac_timeline


def observe_segment_aac(ffprobe, path):
    """Vincula los PTS decodificados con PID e idioma del mismo segmento."""
    data = json.loads(invoke(
        ffprobe, "-v", "error", "-select_streams", "a", "-show_streams",
        "-show_frames", "-show_entries",
        "stream=index,id,codec_name,sample_rate,time_base:stream_tags=language:"
        "frame=stream_index,pts,nb_samples", "-of", "json", path))
    tracks = {}
    by_index = {}
    languages = set()
    pids = set()
    for stream in data["streams"]:
        language = stream.get("tags", {}).get("language")
        pid = stream.get("id")
        index = stream["index"]
        if (stream["codec_name"], stream["sample_rate"], stream["time_base"]) != (
                "aac", "48000", "1/90000"):
            raise ValueError("Unexpected TS AAC format")
        if (language not in {"eng", "spa"} or not pid or pid in pids
                or language in languages or index in by_index):
            raise ValueError("Ambiguous TS AAC identity")
        pids.add(pid)
        languages.add(language)
        identity = (pid, language)
        by_index[index] = identity
        tracks[identity] = []
    for frame in data["frames"]:
        if frame["nb_samples"] != 1024 or type(frame.get("pts")) is not int:
            raise ValueError("Unexpected TS AAC frame shape")
        tracks[by_index[frame["stream_index"]]].append(frame["pts"])
    return tracks


def check_observed_aac_segments(segments):
    """Exige continuidad y detecta una unidad interna retirada del inventario."""
    expected = set(segments[0])
    if {language for _, language in expected} != {"eng", "spa"}:
        raise ValueError("Missing expected TS AAC languages")
    # MKV trae PTS cuantizados al milisegundo antes del remux TS.
    residual = check_aac_timeline(segments, expected, clock_tolerance=90)
    interior = len(segments) // 2
    identity = next(track for track in expected if track[1] == "eng")
    observed = segments[interior][identity]
    if len(observed) < 3:
        raise ValueError("Insufficient observed AAC units for negative control")
    mutated = list(segments)
    mutated[interior] = {**segments[interior], identity: observed[:1] + observed[2:]}
    try:
        check_aac_timeline(mutated, expected, clock_tolerance=90)
    except ValueError as error:
        if not str(error).startswith(f"{identity}: discontinuous PTS in segment {interior} ("):
            raise
    else:
        raise ValueError("Dropped observed AAC unit was not detected")
    return residual


def check_timeline(instants, rate, expected_frames):
    """Compara cada PTS de salida con la cadencia CFR, tolerando 1 ms."""
    points = [Fraction(stamp) for stamp in instants]
    if len(points) != expected_frames or not points:
        raise ValueError("Unexpected decoded frame count")
    start = points[0]
    if any(abs(pts - start - Fraction(index, rate)) > Fraction(1, 1000)
           for index, pts in enumerate(points)):
        raise ValueError("Unexpected decoded frame timeline")
    return points[-1] - start


def check_segments(segments, rate, expected_segments, seconds):
    """Comprueba nombres canónicos y una sola línea temporal de video."""
    actual_names = [name for name, _ in segments]
    if actual_names != [f"segment-{index:03d}.ts" for index in range(expected_segments)]:
        raise ValueError("Missing or unexpected segment identities")
    if any(not instants for _, instants in segments):
        raise ValueError("Missing video frames in segment")
    points = [pts for _, instants in segments for pts in instants]
    check_timeline(points, rate, seconds * rate)


def check_tracks(streams, video_codec):
    """Exige pistas por tipo, formato e idioma reportados por el demuxer."""
    observed = [(track["codec_type"], track["codec_name"],
                 track.get("tags", {}).get("language", "")) for track in streams]
    expected = [("video", video_codec, ""), ("audio", "aac", "eng"),
                ("audio", "aac", "spa"), ("subtitle", "webvtt", "spa")]
    if observed != expected:
        raise ValueError("Unexpected video, audio or subtitle roster")


def check_video_shape(video, width, height, pixel):
    """Compara formato y dimensiones reportados de la salida."""
    if (video["width"], video["height"], video["pix_fmt"]) != (width, height, pixel):
        raise ValueError("Unexpected observed video geometry or pixel format")


def check_tone(pcm, frequency):
    """Distingue tonos de fixture en un intervalo mono PCM de un segundo."""
    if len(pcm) != 48000 * 2:
        raise ValueError("Expected one second of mono PCM")
    previous = 0
    crossings = 0
    for (sample,) in iter_unpack("<h", pcm):
        if previous <= 0 < sample:
            crossings += 1
        previous = sample
    if abs(crossings - frequency) > 5:
        raise ValueError("Observed audio tone differs")


def invoke(executable, *args):
    return subprocess.run([executable, *map(str, args)], check=True, capture_output=True,
                          stdin=subprocess.DEVNULL, timeout=240).stdout


def check_av_bounds(source_offsets, output_offsets):
    """Compara extremos relativos, no sincronía de muestras individuales."""
    # 25 ms admite un cuadro AAC de 1024 muestras a 48 kHz y redondeo.
    if any(abs(actual - expected) > Fraction(25, 1000)
           for expected, actual in zip(source_offsets, output_offsets, strict=True)):
        raise ValueError("Observed A/V timestamp boundary drift")


def av_offsets(ffprobe, path, streams, video_start, video_end):
    offsets = []
    for index, track in enumerate(track for track in streams if track["codec_type"] == "audio"):
        frames = json.loads(invoke(ffprobe, "-v", "error", "-select_streams", f"a:{index}",
                                   "-show_frames", "-show_entries",
                                   "frame=best_effort_timestamp_time,nb_samples", "-of", "json", path))["frames"]
        rate = int(track["sample_rate"])
        starts = [Fraction(frame["best_effort_timestamp_time"]) for frame in frames]
        if not starts or rate != 48000:
            raise ValueError("Expected decoded 48 kHz audio frames")
        ends = [start + Fraction(int(frame["nb_samples"]), rate)
                for start, frame in zip(starts, frames, strict=True)]
        offsets.append((min(starts) - video_start, max(ends) - video_end))
    return offsets


def output_dimensions(width, height, target):
    """Admite reducción par de aspecto intacto, nunca una ampliación."""
    if target is None:
        return width, height
    if (not isinstance(target, (tuple, list)) or len(target) != 2
            or any(type(value) is not int or value <= 0 or value % 2
                   for value in target)):
        raise ValueError("Invalid output geometry: expected positive even dimensions")
    output_width, output_height = target
    # El raster habitual de 854x480 requiere una SAR distinta de 1:1
    # para mantener exactamente 16:9. Se coteja después de codificar.
    widescreen_480 = (output_width, output_height) == (854, 480) and width * 9 == height * 16
    if (output_width > width or output_height > height
            or (width * output_height != height * output_width and not widescreen_480)):
        raise ValueError("Invalid output geometry: expected aspect-preserving reduction")
    return output_width, output_height


def check_display_aspect(video, expected):
    """Coteja geometría y proporción de píxel señaladas por el flujo real."""
    try:
        sar = video["sample_aspect_ratio"]
        ratio = Fraction(sar.replace(":", "/"))
        actual = ratio * Fraction(video["width"], video["height"])
    except (AttributeError, KeyError, TypeError, ValueError, ZeroDivisionError) as error:
        raise ValueError("Invalid observed display aspect") from error
    if ratio <= 0 or actual != expected:
        raise ValueError("Unexpected observed display aspect")


def subtitle_packets(ffprobe, path):
    """Comprueba carga útil y tiempo del subtítulo español conservado en MKV."""
    data = json.loads(invoke(
        ffprobe, "-v", "error", "-select_streams", "s:0", "-show_streams",
        "-show_packets", "-show_data_hash", "sha256", "-show_entries",
        "stream=time_base:packet=pts,duration,data_hash", "-of", "json", path))
    if len(data.get("streams", [])) != 1 or not data.get("packets"):
        raise ValueError("Missing decoded subtitle inventory")
    time_base = Fraction(data["streams"][0]["time_base"])
    return [(int(packet["pts"]) * time_base, int(packet["duration"]) * time_base,
             packet["data_hash"]) for packet in data["packets"]]


def conversion(ffmpeg, ffprobe, case, seconds, work, *, output_geometry=None):
    width, height, fps, pixel = case
    output_width, output_height = output_dimensions(width, height, output_geometry)
    resize = (() if (output_width, output_height) == (width, height) else
              ("-vf", f"scale={output_width}:{output_height}:flags=bilinear"))
    source, output = work / "source.mkv", work / "output.mkv"
    cue = work / "caption.vtt"
    duration = min(seconds, 2)
    cue.write_text(f"WEBVTT\n\n00:00:00.100 --> 00:00:0{duration}.000\nPrueba de subtítulo\n",
                   encoding="utf-8")
    common = ("-nostdin", "-v", "error", "-xerror", "-y", "-filter_threads", "1")
    invoke(ffmpeg, *common,
           "-f", "lavfi", "-i", f"testsrc2=size={width}x{height}:rate={fps}:duration={seconds}",
           "-f", "lavfi", "-i", f"sine=frequency=440:sample_rate=48000:duration={seconds}",
           "-f", "lavfi", "-i", f"sine=frequency=660:sample_rate=48000:duration={seconds}",
           "-i", cue, "-map", "0:v:0", "-map", "1:a:0", "-map", "2:a:0", "-map", "3:s:0",
           "-c:v", "libx265", "-preset", "ultrafast", "-pix_fmt", pixel,
           "-x265-params", "pools=2:frame-threads=2:log-level=error",
           "-c:a", "aac", "-c:s", "copy", "-metadata:s:a:0", "language=eng",
           "-metadata:s:a:1", "language=spa", "-metadata:s:s:0", "language=spa", source)
    stream_info = ("-v", "error", "-show_streams", "-of", "json")
    streams = json.loads(invoke(ffprobe, *stream_info, source))["streams"]
    check_tracks(streams, "hevc")
    advertised = "Main 10" if pixel.endswith("10le") else "Main"
    if (streams[0]["width"], streams[0]["height"], streams[0]["profile"],
            streams[0]["pix_fmt"]) != (width, height, advertised, pixel):
        raise ValueError("Unexpected HEVC profile or geometry")
    started = time.monotonic()
    measured = subprocess.run([ffmpeg, "-nostdin", "-v", "info", "-nostats", "-xerror", "-y",
           "-benchmark", "-threads", "2", "-filter_threads", "1",
           "-copyts", "-i", str(source), "-map", "0", *resize,
           "-c:v", "libx264", "-preset", "ultrafast", "-threads:v", "2",
           "-pix_fmt", "yuv420p", "-fps_mode", "passthrough", "-c:a", "copy",
           "-c:s", "copy", "-g", str(fps * 2), "-sc_threshold", "0",
           "-avoid_negative_ts", "disabled", str(output)],
           check=True, capture_output=True, stdin=subprocess.DEVNULL, timeout=240)
    elapsed = time.monotonic() - started
    converted = json.loads(invoke(ffprobe, *stream_info, output))["streams"]
    check_tracks(converted, "h264")
    check_video_shape(converted[0], output_width, output_height, "yuv420p")
    expected_aspect = Fraction(width, height)
    check_display_aspect(streams[0], expected_aspect)
    check_display_aspect(converted[0], expected_aspect)
    if subtitle_packets(ffprobe, output) != subtitle_packets(ffprobe, source):
        raise ValueError("Observed subtitle payload or timing differs")
    for track, frequency in enumerate((440, 660)):
        pcm = invoke(ffmpeg, *common, "-ss", "0.5", "-i", output, "-map", f"0:a:{track}",
                     "-t", "1", "-ac", "1", "-ar", "48000", "-f", "s16le", "pipe:1")
        check_tone(pcm, frequency)
    report = measured.stderr.decode("utf-8")
    usage = re.search(r"utime=([0-9.]+)s stime=([0-9.]+)s", report)
    rss = re.search(r"maxrss=(\d+)\s*(?:KiB|kB)", report)
    if not usage or not rss:
        raise ValueError("FFmpeg did not report conversion CPU and peak RSS")
    observed_offsets = []
    for path, inventory in ((source, streams), (output, converted)):
        result = json.loads(invoke(ffprobe, "-v", "error", "-select_streams", "v:0",
                                   "-show_frames", "-show_entries",
                                   "frame=best_effort_timestamp_time", "-of", "json", path))
        stamps = [frame["best_effort_timestamp_time"] for frame in result["frames"]]
        check_timeline(stamps, fps, fps * seconds)
        observed_offsets.append(av_offsets(ffprobe, path, inventory, Fraction(stamps[0]),
                                           Fraction(stamps[-1]) + Fraction(1, fps)))
    for source_bounds, output_bounds in zip(*observed_offsets, strict=True):
        check_av_bounds(source_bounds, output_bounds)
    invoke(ffmpeg, *common, "-threads", "2", "-i", output, "-map", "0:v", "-map",
           "0:a", "-f", "null", "-")
    segments = 0
    aac_residual = None
    if seconds >= 60:
        invoke(ffmpeg, *common, "-threads", "2", "-i", source, "-map", "0:v:0",
               "-map", "0:a", *resize, "-c:v", "libx264", "-preset", "ultrafast", "-threads:v", "2",
               "-pix_fmt", "yuv420p", "-fps_mode", "passthrough", "-g", fps * 2,
               "-sc_threshold", 0, "-c:a", "copy", "-f", "segment", "-segment_time", 2,
               work / "segment-%03d.ts")
        observed_segments = []
        observed_aac = []
        for path in sorted(work.glob("segment-*.ts")):
            observed = json.loads(invoke(ffprobe, "-v", "error", "-select_streams", "v:0",
                                         "-show_streams", "-show_frames", "-show_entries",
                                         "frame=best_effort_timestamp_time:"
                                         "stream=codec_name,width,height,pix_fmt,sample_aspect_ratio",
                                         "-of", "json", path))
            if [track["codec_name"] for track in observed["streams"]] != ["h264"]:
                raise ValueError("Expected encoded AVC video in each segment")
            check_video_shape(observed["streams"][0], output_width, output_height, "yuv420p")
            check_display_aspect(observed["streams"][0], expected_aspect)
            observed_aac.append(observe_segment_aac(ffprobe, path))
            observed_segments.append((path.name, [frame["best_effort_timestamp_time"]
                                                 for frame in observed["frames"]]))
        check_segments(observed_segments, fps, seconds // 2, seconds)
        aac_residual = check_observed_aac_segments(observed_aac)
        # Control negativo sobre el inventario observado, sin alterar ningún archivo.
        missing = observed_segments[:1] + observed_segments[2:]
        try:
            check_segments(missing, fps, seconds // 2, seconds)
        except ValueError as error:
            if str(error) != "Missing or unexpected segment identities":
                raise
        else:
            raise ValueError("Missing segment was not detected")
        segments = len(observed_segments)
    return dict(width=width, height=height, output_width=output_width,
                output_height=output_height,
                output_sample_aspect_ratio=converted[0]["sample_aspect_ratio"],
                output_display_aspect="PASS", fps=fps, profile=advertised,
                frames=fps * seconds, media_seconds=seconds, wall_seconds=round(elapsed, 4),
                speed_ratio=round(seconds / elapsed, 3),
                conversion_cpu_seconds=sum(map(float, usage.groups())), peak_rss_kib=int(rss[1]),
                ts_video_continuity="PASS" if segments else "NOT_RUN", ts_segments=segments, ts_missing_segment="REJECTED" if segments else "NOT_RUN",
                ts_aac_continuity="PASS" if segments else "NOT_RUN",
                ts_aac_max_residual_ticks=aac_residual,
                ts_aac_missing_unit="REJECTED" if segments else "NOT_RUN",
                ts_path="HEVC_TO_AVC_SEGMENT_MUX" if segments else "NOT_RUN", av_decode="PASS",
                decoded_video_pts="PASS", output_video_geometry="PASS",
                muxed_tracks="PASS", decoded_audio_tones="PASS",
                subtitle_packet_preservation="PASS", av_boundary_preservation="PASS",
                av_boundary_tolerance_ms=25)


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--seconds", type=int, choices=(2, 60), required=True)
    profile = cli.add_mutually_exclusive_group()
    profile.add_argument("--case-index", type=int, choices=range(len(CASES)))
    profile.add_argument("--uhd-to-hd", action="store_true",
                         help="Run the short UHD Main 10 to 1080p AVC profile")
    cli.add_argument("--uhd-fps", type=int, choices=(30, 60))
    cli.add_argument("--uhd-target-height", type=int, choices=(480, 720, 1080))
    args = cli.parse_args()
    if not args.uhd_to_hd and (args.uhd_fps is not None or args.uhd_target_height is not None):
        cli.error("UHD output options require --uhd-to-hd")
    if args.uhd_to_hd and args.seconds != 2:
        cli.error("The UHD downscale profile is limited to two seconds")
    ffmpeg, ffprobe = shutil.which("ffmpeg"), shutil.which("ffprobe")
    if platform.system() != "Linux" or not ffmpeg or not ffprobe:
        cli.error("Expected Linux with FFmpeg and FFprobe available")
    cases = CASES if args.case_index is None else (CASES[args.case_index],)
    target = None
    if args.uhd_to_hd:
        cases = ((3840, 2160, args.uhd_fps or 30, "yuv420p10le"),)
        target_height = args.uhd_target_height or 1080
        target = {480: (854, 480), 720: (1280, 720), 1080: (1920, 1080)}[target_height]
    rows = []
    for case in cases:
        with tempfile.TemporaryDirectory(prefix="xpr-synthetic-media-") as directory:
            rows.append(conversion(ffmpeg, ffprobe, case, args.seconds, Path(directory),
                                   output_geometry=target))
    print(json.dumps(dict(scope="generic_linux_software", architecture=platform.machine(),
                          ffmpeg=invoke(ffmpeg, "-version").decode().splitlines()[0],
                          subtitle_rendering="NOT_RUN", audio_sync="NOT_RUN",
                          physical_playback="NOT_RUN", cases=rows), indent=2))


if __name__ == "__main__":
    main()

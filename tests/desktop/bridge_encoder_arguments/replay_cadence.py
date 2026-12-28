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


def verify_short_sources(ffmpeg: str, ffprobe: str, work: Path,
                         arguments: list[str]) -> None:
    """Un éxito del proceso no garantiza que haya publicado un cuadro."""
    for rate in (24, 30, 60, 120):
        folder = work / f"single_{rate}"
        folder.mkdir()
        source = folder / "source.mkv"
        run(ffmpeg, "-nostdin", "-v", "error", "-f", "lavfi", "-i",
            f"color=c=blue:s=160x90:r={rate}", "-frames:v", "1", "-c:v", "ffv1", source)
        run(ffmpeg, "-nostdin", "-v", "error", "-xerror", "-i", source,
            *arguments, "-hls_segment_filename", folder / "seg_%05d.ts", folder / "index.m3u8")
        segment = folder / "seg_00000.ts"
        assert "#EXTINF:" in (folder / "index.m3u8").read_text(encoding="utf-8")
        assert segment.stat().st_size > 0, f"One frame at {rate} fps produced an empty segment"
        data = json.loads(run(ffprobe, "-v", "error", "-f", "mpegts", "-count_frames",
                              "-select_streams", "v:0", "-show_entries",
                              "stream=codec_name,nb_read_frames", "-of", "json", segment))
        assert data["streams"] == [{"codec_name": "h264", "nb_read_frames": "1"}]
        pixels = run(ffmpeg, "-nostdin", "-v", "error", "-f", "mpegts", "-i", segment,
                     "-vf", "signalstats,metadata=print:key=lavfi.signalstats.UAVG:file=-",
                     "-an", "-f", "null", "-")
        chroma = [line.split("=", 1)[1] for line in pixels.splitlines()
                  if line.startswith("lavfi.signalstats.UAVG=")]
        assert len(chroma) == 1 and float(chroma[0]) > 200
        print(f"PASS One blue frame at {rate} fps remains one AVC frame")


def verify_offset(ffmpeg: str, ffprobe: str, work: Path, arguments: list[str]) -> None:
    """Conserva el inicio que el mux ya produce ante un desfase de entrada."""
    folder = work / "offset"
    folder.mkdir()
    source = folder / "source.mkv"
    run(ffmpeg, "-nostdin", "-v", "error", "-itsoffset", "0.2", "-f", "lavfi", "-i",
        "color=c=blue:s=160x90:r=60", "-f", "lavfi", "-i",
        "sine=frequency=660:sample_rate=48000", "-t", "1.2",
        "-fps_mode:v", "passthrough", "-c:v", "ffv1", "-c:a", "pcm_s16le", source)
    input_tracks = inspect(ffprobe, source)
    input_gap = Fraction(input_tracks["video"]["start_time"]) - Fraction(input_tracks["audio"]["start_time"])
    assert input_gap == Fraction("0.2")
    observed = {}
    before = [option.replace(":eof_action=pass", "") for option in arguments]
    for name, options in (("baseline", before), ("current", arguments)):
        destination = folder / name
        destination.mkdir()
        run(ffmpeg, "-nostdin", "-v", "error", "-xerror", "-i", source,
            *options, "-hls_segment_filename", destination / "seg_%05d.ts", destination / "index.m3u8")
        output = inspect(ffprobe, destination / "seg_00000.ts")
        assert Fraction(output["video"]["r_frame_rate"]) == 30
        observed[name] = tuple(Fraction(output[kind]["start_time"]) for kind in ("video", "audio"))
    assert observed["current"] == observed["baseline"]
    gap = observed["current"][0] - observed["current"][1]
    print(f"PASS EOF policy preserves mux starts with delayed video input; output gap={gap}")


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
        if options.phase == "green":
            verify_short_sources(ffmpeg, ffprobe, work, arguments)
            verify_offset(ffmpeg, ffprobe, work, arguments)


if __name__ == "__main__":
    main()

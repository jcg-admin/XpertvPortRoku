"""Coteja el perfil AVC del Bridge con FFmpeg y medios sintéticos locales."""
import argparse
from base64 import b64decode
from fractions import Fraction
import json
from pathlib import Path
import shlex
import subprocess
import sys
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
CASES = (
    ("uhd", 3840, 2160, True),
    ("dci", 4096, 2160, True),
    ("portrait", 1080, 1920, False),
    ("small", 640, 360, False),
    ("odd", 641, 359, False),
)


def run(*args: str | Path) -> str:
    """Ejecuta una herramienta local con plazo y conserva su salida."""
    return subprocess.run(args, check=True, capture_output=True, text=True,
                          timeout=30).stdout


def software_arguments(sdk: Path, work: Path) -> list[str]:
    """Recupera los argumentos C# productivos sin iniciar Bridge."""
    output = run(sys.executable, "-B", HERE / "replay.py", sdk, work / "replay")
    records = [line.split() for line in output.splitlines()
               if line.startswith("PASS unknown ")]
    if len(records) != 1 or len(records[0]) != 3:
        raise ValueError("Expected one software encoder argument record")
    args = shlex.split(b64decode(records[0][2], validate=True).decode())
    # El transporte del producto no se ejecuta: se sustituye por archivos locales.
    return args[args.index("-map"):args.index("-hls_segment_filename")]


def generate(ffmpeg: str, path: Path, width: int, height: int, hevc: bool) -> None:
    """Genera tres cuadros; las entradas HEVC incluyen AAC silencioso."""
    size = f"{width}x{height}"
    command = [ffmpeg, "-nostdin", "-v", "error", "-f", "lavfi", "-i",
               f"{'color=c=blue:s' if hevc else 'testsrc=size'}={size}:rate=24"]
    if hevc:
        command += ["-f", "lavfi", "-i", "anullsrc=r=48000:cl=stereo",
                    "-map", "0:v:0", "-map", "1:a:0", "-c:v", "libx265",
                    "-preset", "ultrafast", "-x265-params",
                    "pools=none:frame-threads=1:log-level=error",
                    "-c:a", "aac"]
    else:
        command += ["-c:v", "ffv1"]
    run(*command, "-frames:v", "3", "-t", "0.125", path)


def streams(ffprobe: str, path: Path) -> dict:
    """Lee únicamente el contrato técnico de las pistas generadas."""
    data = json.loads(run(ffprobe, "-v", "error", "-show_entries",
                          "stream=codec_type,codec_name,width,height,channels,sample_aspect_ratio",
                          "-of", "json", path))
    return {track["codec_type"]: track for track in data["streams"]}


def aspect(track: dict) -> Fraction:
    """Incluye el aspecto de píxel que compensa el redondeo de la escala."""
    numerator, denominator = track["sample_aspect_ratio"].split(":")
    return Fraction(track["width"] * int(numerator),
                    track["height"] * int(denominator))


def verify(name: str, initial: dict, result: dict, width: int, height: int,
           hevc: bool) -> None:
    """Rechaza ampliación, desbordes, impares o pérdida de proporción."""
    source, video = initial["video"], result["video"]
    if (source["codec_name"] != ("hevc" if hevc else "ffv1")
            or (source["width"], source["height"]) != (width, height)
            or video["codec_name"] != "h264"
            or not 0 < video["width"] <= min(width, 1920)
            or not 0 < video["height"] <= min(height, 1080)
            or video["width"] % 2 or video["height"] % 2
            or abs(aspect(video) / aspect(source) - 1) > Fraction(1, 100)):
        raise ValueError(f"{name}: output violates the bounded AVC profile")
    if hevc:
        if (initial.get("audio", {}).get("codec_name") != "aac"
                or result.get("audio", {}).get("codec_name") != "aac"
                or result["audio"].get("channels") != 2):
            raise ValueError(f"{name}: expected AAC stereo")
    elif "audio" in initial or "audio" in result:
        raise ValueError(f"{name}: unexpected audio in video-only input or output")


def main() -> None:
    """Ejecuta los casos sin red ni binario de producto."""
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("sdk", type=Path)
    cli.add_argument("ffmpeg", type=Path)
    cli.add_argument("ffprobe", type=Path)
    options = cli.parse_args()
    ffmpeg = options.ffmpeg.resolve(strict=True)
    ffprobe = options.ffprobe.resolve(strict=True)
    rows = []
    with TemporaryDirectory(prefix="xpr-bridge-encoder-media-") as directory:
        work = Path(directory)
        args = software_arguments(options.sdk, work)
        for name, width, height, hevc in CASES:
            folder = work / name
            folder.mkdir()
            source = folder / "source.mkv"
            generate(ffmpeg, source, width, height, hevc)
            run(ffmpeg, "-nostdin", "-v", "error", "-xerror", "-i", source,
                *args, "-hls_segment_filename", folder / "seg_%05d.ts",
                folder / "index.m3u8")
            initial = streams(ffprobe, source)
            result = streams(ffprobe, folder / "seg_00000.ts")
            verify(name, initial, result, width, height, hevc)
            rows.append({"case": name, "input": initial, "output": result})
    print(json.dumps({"scope": "local_software_encoder_fixture",
                      "native_bridge": "NOT_RUN", "cases": rows}, indent=2))


if __name__ == "__main__":
    main()

"""Ejercita selección VOD y el límite de capacidades con fuentes de Roku-only."""

import argparse
from pathlib import Path
import re
import subprocess
import tempfile

from run_candidate_probes import CASE_DIR, PLAYER, PREFS, ROKU, routines
from run_master_handoff_probe import load

HERE = Path(__file__).resolve().parent


def assemble(source):
    """Reutiliza el escenario sintético, conservando las funciones productivas."""
    player = load(source, PLAYER)
    preferences = load(source, PREFS)
    doubles = (CASE_DIR / "doubles.brs").read_bytes()
    for symbol in ("Hardware_CodecSupported", "PcBridge_LoadHost"):
        doubles = doubles.replace(routines(doubles, symbol), routines(preferences, symbol))
    doubles = doubles.replace(b'return {vodUrl: "http://source.invalid/video_media.ts"}',
                              b"return {vodUrl: m.template}")
    doubles = doubles.replace(b'    if Right(url,4) = ".mp4"',
                              b'    if Right(url,5) = ".m3u8" then return "hls"\n    if Right(url,4) = ".mp4"')
    doubles = doubles.replace(b"m.hardwareInfo = {hevc:hevc}",
                              b"m.hardwareInfo = {avc:true, hevc:hevc, av1:m.av1}")
    return b"\n".join((routines(player, "VodVariantScore", "TryStartVod"),
                       (ROKU / "check_value.brs").read_bytes(),
                       doubles[:doubles.index(b"sub Main()")],
                       (HERE / "vod_codec_fixture.brs").read_bytes()))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("brs", type=Path)
    parser.add_argument("--expected", choices=("red", "green"), required=True)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="xpr-vod-codec-") as temp:
        directory = Path(temp)
        (directory / "manifest").write_text("title=VOD codec probe\nmajor_version=1\n")
        program = directory / "probe.brs"
        program.write_bytes(assemble(args.source))
        result = subprocess.run([str(args.brs.resolve(strict=True)), "-r", temp, str(program)],
                                cwd=temp, check=True, capture_output=True, text=True, timeout=20)
    print(result.stdout, end="")
    checks = re.findall(r"(?m)^(PASS|FAIL) \{", result.stdout)
    failures = 5 if args.expected == "red" else 0
    if result.stderr or len(checks) != 15 or checks.count("FAIL") != failures:
        raise SystemExit(f"Unexpected VOD codec probe results: {checks}; {result.stderr}")
    print(f"SUMMARY {args.expected} {len(checks) - failures} PASS {failures} FAIL")


if __name__ == "__main__":
    main()

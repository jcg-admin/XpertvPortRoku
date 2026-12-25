"""Repite de forma local el oráculo puro de telemetría con el ZIP exacto."""
import argparse
from pathlib import Path
import subprocess
import sys
import tempfile
from zipfile import ZipFile

from provenance import ROOT
sys.path.insert(0, str(ROOT / "build/roku-only"))
from run_candidate_probes import routines  # noqa: E402

HERE = Path(__file__).resolve().parent


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("brs", type=Path)
    args = parser.parse_args()
    with ZipFile(args.archive) as book:
        common = routines(book.read("source/b540f.brs"), "HlsAttributes", "HlsVideoCodec",
                          "HlsParseVariants", "HlsCatalogLabel", "HlsCodecSupported",
                          "HlsVariantUrl", "HlsSelectVariant")
        rows = routines(book.read("components/Tasks/7be14.brs"), "FixtureCodecLabel", "FixtureHlsDecisionRows")
    pieces = (common, rows, (HERE / "trace_fixture.brs").read_bytes(),
              (HERE.parent / "check_value.brs").read_bytes())
    with tempfile.TemporaryDirectory(prefix="xpr-native-brs-") as path:
        work = Path(path)
        (work / "manifest").write_text("title=Native replay\nmajor_version=1\n")
        program = work / "test.brs"
        program.write_bytes(b"\n".join(pieces))
        result = subprocess.run([str(args.brs.resolve()), "-r", path, str(program)], timeout=20,
                                capture_output=True, check=True, text=True)
    print(result.stdout, end="")
    if result.stderr or result.stdout.count("PASS {") != 8 or "FAIL {" in result.stdout:
        raise SystemExit("Unexpected BrightScript replay")
    print("SUMMARY 8 BrightScript controls PASS; no hardware executed")


if __name__ == "__main__":
    main()

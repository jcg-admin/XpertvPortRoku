"""Prueba cancelación al volver a la misma categoría, sin Portal."""
import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "tests/roku/catalog_timeout"))

from replay import HERE, PRODUCT, load, routines, run


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("source", type=Path)
    cli.add_argument("brs", type=Path)
    args = cli.parse_args()
    names = ["LoadVodPage", "OnVodPageResp", "OnVodPageError", "MaybeLoadMoreVod",
             "IsVodSection", "SetGridError", "VodPageContext", "OwnedVodPageEvent",
             "RetireVodPage", "ResetVodPageRoute", "RetryFailedVodPage", "RecordVodPageFailure"]
    original = (HERE / "catalog_fixture.brs").read_bytes()
    support, marker, _ = original.partition(b"sub Main()")
    if not marker:
        raise ValueError("Catalogue fixture has no entrypoint")
    program = b"\n".join((routines(load(args.source, PRODUCT), names),
                          (HERE.parent / "check_value.brs").read_bytes(), support,
                          (HERE / "revisit_fixture.brs").read_bytes(),
                          b'\nsub DiagnosticsEmit(kind, outcome, code, elapsed)\nend sub\n'))
    result = run(args.brs, program)
    print(result.stdout, end="")
    lines = result.stdout.splitlines()
    if (result.stderr or lines[-1:] != ["FAILURES= 0"]
            or sum(line.startswith("PASS ") for line in lines) != 8):
        raise SystemExit(f"Unexpected catalogue revisit evidence: {result.stderr}")
    print("SUMMARY catalogue_revisit 8 PASS 0 FAIL")


if __name__ == "__main__":
    main()

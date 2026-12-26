"""Prueba las URI de segmentos emitidas por el proxy Live real."""

import argparse
from pathlib import Path
import re
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))

from run_candidate_probes import ROKU, routines
from run_master_handoff_probe import load


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("brs", type=Path)
    parser.add_argument("--expected", choices=("red", "uri_only", "green"), required=True)
    args = parser.parse_args()
    proxy = load(args.source, "components/Tasks/68d2f.brs")
    parser_source = load(args.source, "source/b540f.brs")
    setup = routines((ROKU / "manifest_window.brs").read_bytes(), "reset_window")
    with tempfile.TemporaryDirectory(prefix="xpr-hls-segment-origin-") as tmp:
        stage = Path(tmp)
        (stage / "manifest").write_text("title=HLS segment origin\nmajor_version=1\n")
        program = stage / "probe.brs"
        program.write_bytes(b"\n".join((proxy, parser_source, setup, (HERE / "segment_origin_fixture.brs").read_bytes(),
                                       (ROKU / "check_value.brs").read_bytes())))
        result = subprocess.run([str(args.brs.resolve(strict=True)), "-r", tmp, str(program)],
                                text=True, capture_output=True, check=False, timeout=20)
    print(result.stdout, end="")
    checks = re.findall(r"(?m)^(PASS|FAIL) \{", result.stdout)
    expected = ["FAIL", "FAIL", "PASS", "FAIL", "PASS", "PASS", "PASS", "FAIL", "FAIL"]
    expected += ["FAIL"] * 3
    if args.expected == "uri_only":
        expected = ["PASS"] * 9 + ["FAIL"] * 3
    if args.expected == "green":
        expected = ["PASS"] * 12
    fails = expected.count("FAIL")
    if (result.returncode or result.stderr or checks != expected
            or result.stdout.splitlines().count(f"FAILURES= {fails}") != 1):
        raise SystemExit(f"Unexpected outcomes: {checks}; {result.stderr}")
    print(f"SUMMARY {args.expected} {len(checks) - fails} PASS {fails} FAIL")


if __name__ == "__main__":
    main()

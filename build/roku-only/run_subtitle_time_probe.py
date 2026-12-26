"""Prueba instantes fraccionarios de subtítulos sintéticos."""

import argparse
from pathlib import Path
import re
import subprocess
import tempfile

from run_candidate_probes import ROKU, routines
from run_master_handoff_probe import load

HERE = Path(__file__).resolve().parent


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("brs", type=Path)
    parser.add_argument("--expected", choices=("red", "green"), required=True)
    args = parser.parse_args()
    source = load(args.source, "components/5ac93.brs")
    names = ["RenderSubAt", "NudgeSub", "CurPos"]
    if b"function SubtitlePosition(" in source:
        names.append("SubtitlePosition")
    player = routines(source, *names)
    with tempfile.TemporaryDirectory(prefix="xpr-subtitle-time-") as tmp:
        stage = Path(tmp)
        (stage / "manifest").write_text("title=Subtitle time probe\nmajor_version=1\n")
        program = stage / "probe.brs"
        program.write_bytes(b"\n".join((player, (HERE / "subtitle_time_fixture.brs").read_bytes(),
                                       (ROKU / "check_value.brs").read_bytes())))
        result = subprocess.run([str(args.brs.resolve(strict=True)), "-r", tmp, str(program)],
                                text=True, capture_output=True, check=True, timeout=20)
    print(result.stdout, end="")
    checks = re.findall(r"(?m)^(PASS|FAIL) \{", result.stdout)
    expected = ["FAIL", "PASS", "FAIL", "FAIL", "FAIL"]
    if args.expected == "green":
        expected = ["PASS"] * 5
    fails = expected.count("FAIL")
    diagnostics = result.stderr.splitlines()
    valid_diagnostics = (len(diagnostics) == 1 and all(
        "Attempting to return value of type Float, but function CurPos declares return value of type Integer" in row
        for row in diagnostics)) if args.expected == "red" else not diagnostics
    if not valid_diagnostics or checks != expected or result.stdout.splitlines()[-1:] != [f"FAILURES= {fails}"]:
        raise SystemExit(f"Unexpected outcomes: {checks}; {result.stderr}")
    print(f"SUMMARY {args.expected} {len(checks) - fails} PASS {fails} FAIL")


if __name__ == "__main__":
    main()

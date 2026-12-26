"""Prueba el plazo de buffering productivo sin Roku ni espera real."""

import argparse
from pathlib import Path
import re
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / ".agents/tools/roku"))
from source_locator import current


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("channel", type=Path)
    parser.add_argument("brs", type=Path)
    parser.add_argument("--expected", choices=("red", "green"), required=True)
    args = parser.parse_args()
    source = current(args.channel, "components/17c82.brs").read_bytes()
    routines = []
    for name in (b"RecoveryWatch", b"OnRecoveryWatch"):
        match, = re.findall(rb"(?ms)^sub " + name + rb"\([^\n]*\n.*?^end sub\r?\n", source)
        routines.append(match)
    with tempfile.TemporaryDirectory(prefix="xpr-watch-replay-") as tmp:
        stage = Path(tmp)
        (stage / "manifest").write_text("title=Watch replay\nmajor_version=1\n")
        components = stage / "components"
        components.mkdir()
        (components / "WatchFixture.xml").write_text(
            '<component name="WatchFixture" extends="Group">'
            '<script type="text/brightscript" uri="pkg:/components/fixture.brs" />'
            '</component>')
        host = stage / "host.brs"
        host.write_text('sub Main()\nCreateObject("roSGNode", "WatchFixture")\nend sub\n')
        fixture = components / "fixture.brs"
        fixture.write_bytes(b"\n".join([*routines, (HERE / "watch_fixture.brs").read_bytes(),
                             (HERE.parent / "check_value.brs").read_bytes(),
                             b"function SafeStr(value as Dynamic) as String\nreturn value\nend function\n"]))
        result = subprocess.run([str(args.brs.resolve(strict=True)), "-r", tmp, str(host)],
                                check=True, text=True, capture_output=True, timeout=20)
    print(result.stdout, end="")
    outcomes = re.findall(r"(?m)^(PASS|FAIL) \{", result.stdout)
    expected = 3 if args.expected == "red" else 0
    if result.stderr or len(outcomes) != 6 or outcomes.count("FAIL") != expected:
        raise SystemExit(f"Unexpected outcomes: {outcomes}; {result.stderr}")
    print(f"SUMMARY {args.expected} {len(outcomes) - expected} PASS {expected} FAIL")


if __name__ == "__main__":
    main()

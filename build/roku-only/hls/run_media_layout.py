"""Verifica el traspaso de listas de medios no aptas para reescritura."""

import argparse
from pathlib import Path
import re
import subprocess
import tempfile
import sys
from zipfile import ZipFile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))

from run_candidate_probes import ROKU, routines


def load(source, name):
    if source.is_dir():
        return (source / name).read_bytes()
    with ZipFile(source) as archive:
        return archive.read(name)


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("source", type=Path)
    cli.add_argument("brs", type=Path)
    cli.add_argument("--expected", choices=("red", "green"), required=True)
    args = cli.parse_args()
    proxy = load(args.source, "components/Tasks/68d2f.brs")
    proxy, count = re.subn(rb"(?ms)^function FetchManifest\([^\n]*\n.*?^end function\r?\n", b"", proxy)
    if count != 1:
        raise ValueError("Cannot replace transport boundary")
    player = routines(load(args.source, "components/5ac93.brs"), "OnProxyError")
    parser = load(args.source, "source/b540f.brs")
    fixture = (HERE / "media_layout_fixture.brs").read_bytes()
    setup = routines((ROKU / "manifest_window.brs").read_bytes(), "reset_window")
    checker = (ROKU / "check_value.brs").read_bytes()
    with tempfile.TemporaryDirectory(prefix="xpr-media-layout-probe-") as temp:
        stage = Path(temp)
        (stage / "manifest").write_text("title=Live media layout handoff\nmajor_version=1\n")
        probe = stage / "probe.brs"
        probe.write_bytes(b"\n".join((proxy, player, parser, setup, fixture, checker)))
        result = subprocess.run([str(args.brs.resolve(strict=True)), "-r", temp, str(probe)],
                                check=True, capture_output=True, text=True, timeout=25)
    print(result.stdout, end="")
    checks = re.findall(r"(?m)^(PASS|FAIL) \{", result.stdout)
    failures = 12 if args.expected == "red" else 0
    expected = ["FAIL"] * failures + ["PASS"] * (14 - failures)
    if result.stderr or checks != expected or result.stdout.splitlines()[-1:] != [f"FAILURES= {failures}"]:
        raise SystemExit(f"Unexpected handoff results: {checks}; {result.stderr}")
    print(f"SUMMARY {args.expected} {len(checks) - failures} PASS {failures} FAIL")


if __name__ == "__main__":
    main()

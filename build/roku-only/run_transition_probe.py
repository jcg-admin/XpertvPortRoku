"""Reproduce los avisos obsoletos y su corrección sobre ambos ZIP."""

import argparse
from pathlib import Path
import re
import subprocess
import tempfile
from zipfile import ZipFile

from profile_script_paths import read_archive_script
from run_candidate_probes import ROKU, routines

HERE = Path(__file__).resolve().parent


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("archive", type=Path)
    cli.add_argument("brs", type=Path)
    cli.add_argument("--expected", choices=("red", "green"), required=True)
    args = cli.parse_args()
    with ZipFile(args.archive) as archive:
        source = read_archive_script(archive, "components/17c82.brs")
        help_routine = routines(read_archive_script(archive, "source/f08ac.brs"), "Help_Get")
    body = routines(source, "OnVodDetailWarning", "CloseVodDetail", "OnCodecWarningButton",
                    "ShowVodPlaybackError", "PlayVodDetail")
    if b"sub ClearPlaybackWarning()" in source:
        body += routines(source, "ClearPlaybackWarning")
    if b"sub RetireVodDetailWarning()" in source:
        body += routines(source, "RetireVodDetailWarning")
    fixture = (HERE / "transition_fixture.brs").read_bytes()
    checker = (ROKU / "check_value.brs").read_bytes()
    with tempfile.TemporaryDirectory() as directory:
        work = Path(directory)
        (work / "manifest").write_text("title=Playback transition probe\nmajor_version=1\n")
        program = work / "probe.brs"
        program.write_bytes(b"\n".join((body, help_routine, fixture, checker)))
        proc = subprocess.run([str(args.brs.resolve(strict=True)), "-r", directory, str(program)],
                              check=True, capture_output=True, text=True, timeout=25)
    print(proc.stdout, end="")
    outcomes = re.findall(r"(?m)^(PASS|FAIL) \{", proc.stdout)
    if (proc.stderr or len(outcomes) != 18 or
            (args.expected == "green" and outcomes.count("FAIL") != 0) or
            (args.expected == "red" and outcomes.count("FAIL") != 15)):
        raise SystemExit(f"Unexpected {args.expected} results: {outcomes}; {proc.stderr}")
    print(f"SUMMARY {args.expected} {outcomes.count('PASS')} PASS {outcomes.count('FAIL')} FAIL")


if __name__ == "__main__":
    main()

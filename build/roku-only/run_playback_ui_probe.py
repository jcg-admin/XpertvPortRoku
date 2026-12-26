"""Valida la presentación desde el callback productivo de Video."""
import argparse
from pathlib import Path
import subprocess
import tempfile

from run_candidate_probes import ROKU, routines

HERE = Path(__file__).resolve().parent


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("source", type=Path, help="BrightScript de VideoPlayer")
    cli.add_argument("brs", type=Path)
    cli.add_argument("--expected", choices=("red", "green"), required=True)
    args = cli.parse_args()
    data = args.source.read_bytes()
    names = ["OnVideoState"]
    if b"sub SetPlaybackUiState(" in data:
        names.append("SetPlaybackUiState")
    with tempfile.TemporaryDirectory(prefix="xpr-playback-ui-") as tmp:
        stage = Path(tmp)
        program = stage / "probe.brs"
        program.write_bytes(b"\n".join((routines(data, *names),
                                        (HERE / "playback_ui_fixture.brs").read_bytes(),
                                        (ROKU / "check_value.brs").read_bytes())))
        result = subprocess.run([str(args.brs.resolve(strict=True)), "-r", tmp, str(program)],
                                text=True, capture_output=True, check=True, timeout=20)
    print(result.stdout, end="")
    outcomes = [line.split()[0] for line in result.stdout.splitlines()
                if line.startswith(("PASS ", "FAIL "))]
    expected = ["PASS", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL", "PASS", "PASS", "FAIL", "PASS"]
    if args.expected == "green":
        expected = ["PASS"] * 10
    if result.stderr or outcomes != expected:
        raise SystemExit(f"Unexpected playback UI results: {outcomes}; {result.stderr}")
    print(f"SUMMARY playback_ui {outcomes.count('PASS')} PASS {outcomes.count('FAIL')} FAIL")


if __name__ == "__main__":
    main()

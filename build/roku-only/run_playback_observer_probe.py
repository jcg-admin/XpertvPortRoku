"""Prueba el observador Video en el perfil recompuesto, sin dispositivo."""
import argparse
from pathlib import Path
import subprocess
import tempfile

from profile_script_paths import read_script
from run_candidate_probes import ROKU, routines

HERE = Path(__file__).resolve().parent


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("stage", type=Path)
    cli.add_argument("brs", type=Path)
    args = cli.parse_args()
    player = read_script(args.stage, "components/5ac93.brs")
    body = routines(player, "BeginPlaybackObservation", "EndPlaybackObservation",
                    "PlaybackObservationState", "PlaybackObservationFormat",
                    "PlaybackObservationNumber", "OnPlaybackObservation")
    with tempfile.TemporaryDirectory(prefix="xpr-playback-observer-") as tmp:
        stage = Path(tmp)
        script = stage / "replay.brs"
        script.write_bytes(b"\n".join((body, (HERE / "playback_observer_fixture.brs").read_bytes(),
                                       (ROKU / "check_value.brs").read_bytes())))
        result = subprocess.run([str(args.brs.resolve(strict=True)), "-r", tmp, str(script)],
                                text=True, capture_output=True, timeout=15, check=True)
    print(result.stdout, end="")
    lines = result.stdout.splitlines()
    if result.stderr or sum(line.startswith("PASS ") for line in lines) != 14 or lines[-1:] != ["FAILURES= 0"]:
        raise SystemExit(f"Unexpected playback observer diagnostics: {result.stderr}")


if __name__ == "__main__":
    main()

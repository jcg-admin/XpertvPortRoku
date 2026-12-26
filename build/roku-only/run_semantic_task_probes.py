"""Compara rutinas productivas antes y después del renombramiento, sin red."""
import argparse
from pathlib import Path
import subprocess
import tempfile

from profile_script_paths import read_script
from run_candidate_probes import ROKU, routines

HERE = Path(__file__).resolve().parent


def run(brs, code, fixture, count):
    with tempfile.TemporaryDirectory(prefix="xpr-semantic-task-") as tmp:
        stage = Path(tmp)
        script = stage / "probe.brs"
        script.write_bytes(b"\n".join((*code, fixture.read_bytes(), (ROKU / "check_value.brs").read_bytes())))
        result = subprocess.run([str(brs), "-r", tmp, str(script)], capture_output=True,
                                text=True, check=True, timeout=20)
    print(result.stdout, end="")
    lines = result.stdout.splitlines()
    if (result.stderr or lines[-1:] != ["FAILURES= 0"]
            or sum(line.startswith("PASS ") for line in lines) != count):
        raise SystemExit(f"Unexpected task probe: {fixture.name}; {result.stderr}")


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("stage", type=Path)
    cli.add_argument("brs", type=Path)
    cli.add_argument("--subtitle", default="components/Tasks/subtitle_task.brs")
    cli.add_argument("--vod-probe", default="components/Tasks/vod_probe_task.brs")
    cli.add_argument("--hls-parser", default="source/b540f.brs")
    args = cli.parse_args()
    brs = args.brs.resolve(strict=True)
    subtitle = (args.stage / args.subtitle).read_bytes()
    vod_probe = (args.stage / args.vod_probe).read_bytes()
    hls = read_script(args.stage, args.hls_parser)
    run(brs, [routines(subtitle, "BytesToUtf8", "EncodeUtf8", "IsValidUtf8", "Cp1252",
                       "ParseSrt", "ParseBlock", "HmsToSec")], HERE / "subtitle_task_fixture.brs", 5)
    run(brs, [routines(vod_probe, "ProbeCompatibleHls"), hls], HERE / "vod_probe_task_fixture.brs", 7)
    print("SUMMARY semantic_task_probes 12 PASS 0 FAIL")


if __name__ == "__main__":
    main()

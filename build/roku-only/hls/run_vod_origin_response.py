"""Contrasta cuerpos no HLS con listas válidas de orígenes alternos."""

import argparse
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from run_candidate_probes import ROKU, routines
from run_master_handoff_probe import load, load_named_task

RED_LABELS = {
    "non-HLS body tries the alternate with its own headers",
    "non-HLS body cannot own playback",
    "valid alternate resolves child URI",
    "valid alternate classifies selected",
    "mixed invalid and incompatible remains unresolved",
    "no URL is promoted from non-HLS response",
}


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("source", type=Path)
    cli.add_argument("brs", type=Path)
    cli.add_argument("--expected", choices=("red", "green"), required=True)
    args = cli.parse_args()
    task = routines(load_named_task(
        args.source, "components/Tasks/vod_probe_task.brs", "components/Tasks/7be14.brs"
    ), "ProbeCompatibleHls")
    with tempfile.TemporaryDirectory(prefix="xpr-vod-origin-") as tmp:
        stage = Path(tmp)
        (stage / "manifest").write_text("title=VOD origin response probe\nmajor_version=1\n")
        program = stage / "probe.brs"
        program.write_bytes(b"\n".join((task, load(args.source, "source/b540f.brs"),
                                        (HERE / "vod_origin_response_fixture.brs").read_bytes(),
                                        (ROKU / "check_value.brs").read_bytes())))
        result = subprocess.run([str(args.brs.resolve(strict=True)), "-r", tmp, str(program)],
                                capture_output=True, text=True, timeout=20)
    print(result.stdout, end="")
    checks = [(kind, json.loads(row)["label"]) for kind, row in
              re.findall(r"(?m)^(PASS|FAIL) (\{.*\})$", result.stdout)]
    failed = {label for kind, label in checks if kind == "FAIL"}
    expected = RED_LABELS if args.expected == "red" else set()
    footer = re.findall(r"(?m)^FAILURES=\s*(\d+)\s*$", result.stdout)
    if (result.returncode or result.stderr or len(checks) != 12 or len({label for _, label in checks}) != 12
            or failed != expected or footer != [str(len(failed))]):
        raise SystemExit(f"Unexpected VOD origin results: {checks} {result.stderr}")
    print(f"SUMMARY vod_origin {args.expected} {12 - len(failed)} PASS {len(failed)} FAIL")


if __name__ == "__main__":
    main()

"""Prueba la propiedad del traspaso del proxy con rutas sintéticas."""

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
    symbols = ["OnVodUrlSet", "OnProxyReady", "OnProxyError"]
    if b"sub RetireProxyForVod()" in source:
        symbols.append("RetireProxyForVod")
    if b"StreamFormatForUrl(url)" in routines(source, "OnVodUrlSet"):
        symbols.append("StreamFormatForUrl")
    player = routines(source, *symbols)
    with tempfile.TemporaryDirectory(prefix="xpr-proxy-owner-") as tmp:
        stage = Path(tmp)
        (stage / "manifest").write_text("title=Proxy owner\nmajor_version=1\n")
        program = stage / "probe.brs"
        program.write_bytes(b"\n".join((player, (HERE / "vod_live_owner_fixture.brs").read_bytes(),
                                       (ROKU / "check_value.brs").read_bytes())))
        result = subprocess.run([str(args.brs.resolve(strict=True)), "-r", tmp, str(program)],
                                text=True, capture_output=True, check=True, timeout=20)
    print(result.stdout, end="")
    checks = re.findall(r"(?m)^(PASS|FAIL) \{", result.stdout)
    fails = 3 if args.expected == "red" else 0
    if result.stderr or len(checks) != 5 or checks.count("FAIL") != fails:
        raise SystemExit(f"Unexpected outcomes: {checks}; {result.stderr}")
    print(f"SUMMARY {args.expected} {len(checks) - fails} PASS {fails} FAIL")


if __name__ == "__main__":
    main()

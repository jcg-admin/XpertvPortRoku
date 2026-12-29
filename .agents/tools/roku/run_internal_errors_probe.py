"""Prueba emisión de códigos propios sin abrir una conexión."""
import argparse
from pathlib import Path
import sys

FIXTURES = Path(__file__).resolve().parents[3] / "tests/roku/catalog_timeout"
sys.path.insert(0, str(FIXTURES))

from replay import HERE, load, routines, run


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("source", type=Path)
    cli.add_argument("brs", type=Path)
    cli.add_argument("--expected", choices=("red", "green"), required=True)
    args = cli.parse_args()
    portal = "components/portal/PortalRequestTask.brs"
    portal_body = load(args.source, portal)
    entry = "PortalRequestTask" if b"sub PortalRequestTask()" in portal_body else "XuperTask"
    snippets = [
        routines(load(args.source, "components/bridge/BridgeTask.brs"), ["RunBridgeTask"]),
        routines(portal_body, [entry]),
        routines(load(args.source, "components/VideoPlayer/hls/ManifestProxy.brs"), ["RunProxy"]),
    ]
    fixture = (HERE / "internal_errors_fixture.brs").read_bytes()
    if entry == "PortalRequestTask":
        fixture = fixture.replace(b"    XuperTask()", b"    PortalRequestTask()")
    checker = (HERE.parent / "check_value.brs").read_bytes()
    result = run(args.brs, b"\n".join((*snippets, fixture, checker)))
    print(result.stdout, end="")
    outcomes = [line.split()[0] for line in result.stdout.splitlines()
                if line.startswith(("PASS ", "FAIL "))]
    expected = ["FAIL", "PASS", "FAIL", "FAIL"] if args.expected == "red" else ["PASS"] * 4
    if result.stderr or outcomes != expected:
        raise SystemExit(f"Unexpected outcomes: {outcomes}; {result.stderr}")
    print(f"SUMMARY internal_errors {outcomes.count('PASS')} PASS {outcomes.count('FAIL')} FAIL")


if __name__ == "__main__":
    main()

"""Repite XuperTask con reloj/transferencias falsos; conserva sus ramas reales."""
import argparse
from pathlib import Path

from replay import HERE, load, routines, run


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("source", type=Path)
    cli.add_argument("brs", type=Path)
    args = cli.parse_args()
    code = routines(load(args.source, "components/Tasks/9c751.brs"), ["XuperTask"])
    adapters = {
        b'CreateObject("roUrlTransfer")': b"SyntheticTransfer()",
        b'CreateObject("roMessagePort")': b"{}",
        b"wait(timeoutMs, port)": b"WaitControlled(timeoutMs, port)",
        b'type(msg) <> "roUrlEvent"': b"msg.syntheticUrlEvent <> true",
    }
    for before, after in adapters.items():
        if code.count(before) != 1:
            raise SystemExit("Unexpected transport dependency boundary")
        code = code.replace(before, after)
    fixture = (HERE / "transport_fixture.brs").read_bytes()
    checker = (HERE.parent / "check_value.brs").read_bytes()
    result = run(args.brs, b"\n".join((code, fixture, checker)))
    print(result.stdout, end="")
    if result.stderr or result.stdout.count("PASS {") != 9 or "FAIL {" in result.stdout:
        raise SystemExit("Unexpected results in transport replay: " + result.stderr)
    print("SUMMARY transport 9 PASS; fake clock and no network")


if __name__ == "__main__":
    main()

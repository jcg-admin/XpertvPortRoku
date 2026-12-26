"""Repite XuperTask con reloj/transferencias falsos; conserva sus ramas reales."""
import argparse
from xml.etree import ElementTree
from pathlib import Path

from run_catalog_timeout import HERE, load, routines, run


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("source", type=Path)
    cli.add_argument("brs", type=Path)
    args = cli.parse_args()
    manifest = ElementTree.fromstring(load(args.source, "components/Tasks/XuperTask.xml"))
    allowed = {"pkg:/components/Tasks/9c751.brs", "pkg:/components/Tasks/portal_request_task.brs"}
    (uri,) = [script.get("uri") for script in manifest.findall("script") if script.get("uri") in allowed]
    code = routines(load(args.source, uri.removeprefix("pkg:/")), ["XuperTask"])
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

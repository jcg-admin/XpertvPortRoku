"""Repite el parser existente con escenas inertes y códigos de sesión ficticios."""
import argparse
from pathlib import Path

from run_catalog_timeout import HERE, load, routines, run


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("source", type=Path)
    cli.add_argument("brs", type=Path)
    cli.add_argument("--expected", choices=("red", "green"), required=True)
    args = cli.parse_args()
    code = routines(load(args.source, "source/a7f19.brs"), ["Api_ParseOp"])
    body = b"\n".join((code, (HERE / "parser_fixture.brs").read_bytes(),
                       (HERE.parent / "check_value.brs").read_bytes()))
    result = run(args.brs, body)
    print(result.stdout, end="")
    expected = (6, 0) if args.expected == "green" else (3, 3)
    actual = (result.stdout.count("PASS {"), result.stdout.count("FAIL {"))
    if result.stderr or actual != expected:
        raise SystemExit("Unexpected native parser probe: " + result.stderr)
    print(f"SUMMARY parser {args.expected} {actual[0]} PASS {actual[1]} FAIL")


if __name__ == "__main__":
    main()

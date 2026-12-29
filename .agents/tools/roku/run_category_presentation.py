"""Ejecuta navegación de géneros de producción con un doble de transporte."""

import argparse
from pathlib import Path
import re
import sys

from source_locator import current

ROOT = Path(__file__).resolve().parents[3]
FIXTURES = ROOT / "tests/roku/catalog_timeout"
sys.path.insert(0, str(FIXTURES))
from replay import routines, run


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("source", type=Path)
    cli.add_argument("brs", type=Path)
    cli.add_argument("--expected", choices=("red", "green"), required=True)
    args = cli.parse_args()
    content = current(args.source, "components/HomeScreen/HomeScreen.brs").read_bytes()
    assignment, = re.findall(rb"(?m)^    m.VOD_GENRES = \[\r?\n[\s\S]*?^    \]", content)
    setup = b"sub ConfigureGenres()\n" + assignment + b"\nend sub\n"
    names = ["LoadVodPage", "SetGridError"]
    if b"function CategoryDisplayName(" in content:
        names.append("CategoryDisplayName")
    else:
        setup += b"function CategoryDisplayName(category)\n    return SafeStr(category.name)\nend function\n"
    program = b"\n".join((setup, routines(content, names), (FIXTURES / "category_presentation.brs").read_bytes(),
                          (FIXTURES.parent / "check_value.brs").read_bytes()))
    result = run(args.brs, program)
    print(result.stdout, end="")
    outcomes = re.findall(r"(?m)^(PASS|FAIL) \{", result.stdout)
    expected = 5 if args.expected == "red" else 0
    if result.stderr or len(outcomes) != 34 or outcomes.count("FAIL") != expected:
        raise SystemExit(f"Unexpected category presentation results: {outcomes}; {result.stderr}")
    print(f"SUMMARY category_presentation {34 - expected} PASS {expected} FAIL")


if __name__ == "__main__":
    main()

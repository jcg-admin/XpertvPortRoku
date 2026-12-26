"""Extrae las rutinas ejecutables reales del ZIP o del directorio productivo."""
import argparse
from pathlib import Path
import re
import subprocess
import sys
import tempfile
from zipfile import ZipFile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / ".agents/tools/roku"))
from source_locator import alternatives, current

PRODUCT = "components/17c82.brs"


def load(root, name):
    if root.is_dir():
        return current(root, name).read_bytes()
    with ZipFile(root) as package:
        matches = [member for member in package.namelist() if member in alternatives(name)]
        if len(matches) != 1:
            raise ValueError(f"Missing or ambiguous archive source: {name}")
        return package.read(matches[0])


def routines(source, names):
    blocks = []
    for name in names:
        pattern = rb"(?m)^(sub|function) " + name.encode() + rb"\([^\n]*\n[\s\S]*?^end \1\r?\n"
        match, = list(re.finditer(pattern, source))
        blocks.append(match[0])
    return b"\n".join(blocks)


def run(brs, program):
    with tempfile.TemporaryDirectory(prefix="xpr-catalog-") as tmp:
        root = Path(tmp)
        (root / "manifest").write_text("title=Catalog replay\nmajor_version=1\n")
        file = root / "catalog.brs"
        file.write_bytes(program)
        return subprocess.run([str(brs.resolve()), "-r", tmp, str(file)], check=True,
                              text=True, capture_output=True, timeout=25)


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("source", type=Path)
    cli.add_argument("brs", type=Path)
    cli.add_argument("--expected", choices=("red", "green"), required=True)
    args = cli.parse_args()
    names = ["LoadVodPage", "OnVodPageResp", "OnVodPageError", "MaybeLoadMoreVod",
             "IsVodSection", "SetGridError"]
    content = load(args.source, PRODUCT)
    if args.expected == "green":
        names += ["VodPageContext", "OwnedVodPageEvent", "RetireVodPage",
                  "ResetVodPageRoute", "RetryFailedVodPage", "RecordVodPageFailure",
                  "ResumeVodPageAfterRenewal", "OnStart"]
    fixture = (HERE / "catalog_fixture.brs").read_bytes()
    expected_count = 21
    if args.expected == "green":
        fixture = fixture.replace(b"    ' EXTENDED_CATALOG_TESTS", (HERE / "extended_fixture.brs").read_bytes())
        expected_count += 10
    checker = (HERE.parent / "check_value.brs").read_bytes()
    result = run(args.brs, b"\n".join((routines(content, names), checker,
                                    fixture)))
    print(result.stdout, end="")
    checks = re.findall(r"(?m)^(PASS|FAIL) \{", result.stdout)
    fail = checks.count("FAIL")
    if (result.stderr or len(checks) != expected_count or (args.expected == "green" and fail)
            or (args.expected == "red" and fail < 8)):
        raise SystemExit("Unexpected execution of catalog repro: " + result.stderr)
    print(f"SUMMARY {args.expected} {len(checks) - fail} PASS {fail} FAIL")


if __name__ == "__main__":
    main()

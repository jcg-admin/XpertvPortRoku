"""Prueba callbacks de renovación sin iniciar Portal ni OTA."""

import argparse
import json
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory

from source_locator import current

ROOT = Path(__file__).resolve().parents[3]
HERE = ROOT / "tests/roku"
SOURCE = current(ROOT / "xupertv-roku", "components/MainScene.brs")
FIXTURE = HERE / "fixtures/product-probes/renewal-callback-ownership.brs"


def run(brs):
    """Extrae las dos rutinas sin cambiar su cuerpo ni su orden."""
    fixture = FIXTURE.read_bytes()
    code = SOURCE.read_bytes()
    parts = []
    for symbol in (b"OnRenewSnToken", b"OnRenewActive"):
        matches = re.findall(rb"^sub " + symbol + rb"\(.*?^end sub\r?\n", code, re.M | re.S)
        if len(matches) != 1:
            raise ValueError("Missing or ambiguous production callback")
        parts.extend(matches)
    expected = [x.decode() for x in re.findall(rb'^\s+check_value\("([^"]+)"', fixture, re.M)]
    if len(expected) != 10 or len(set(expected)) != 10:
        raise ValueError("Incomplete stale-session test population")
    with TemporaryDirectory(prefix="renewal-ownership-probe-") as directory:
        host = Path(directory)
        (host / "manifest").write_text("title=Session guard\nmajor_version=1\nminor_version=0\nbuild_version=0\n")
        program = host / "probe.brs"
        program.write_bytes(b"\n".join(parts + [fixture]))
        result = subprocess.run([str(brs), "-r", directory, str(HERE / "check_value.brs"), str(program)],
                                text=True, capture_output=True, timeout=25, check=True)
    lines = result.stdout.splitlines()
    observed = [json.loads(line[5:]) for line in lines if line.startswith("PASS ")]
    if (result.stderr or len(lines) != 11 or lines[-1] != "FAILURES= 0"
            or [r["label"] for r in observed] != expected
            or any(r["actual"] != r["expected"] for r in observed)):
        raise ValueError("Stale-session probe failed:\n" + result.stdout + result.stderr)
    return result.stdout


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--brs", type=Path, required=True)
    args = parser.parse_args()
    binary = args.brs.resolve(strict=True)
    if subprocess.check_output([str(binary), "--version"], text=True).strip() != "0.45.0":
        parser.error("Expected brs 0.45.0")
    print(run(binary), end="")

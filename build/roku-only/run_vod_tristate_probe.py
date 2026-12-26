"""Detecta una negación sobre capacidad desconocida aunque brs devuelva cero."""

import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess
import tempfile

from run_vod_codec_probe import assemble

HERE = Path(__file__).resolve().parent
ERROR = "Attempting to NOT non-boolean value. value type: Invalid"
EXPECTED_LABELS = ["unknown_av1_hevc_false " + part for part in ("selected", "direct", "bridge")]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("brs", type=Path)
    parser.add_argument("--expected", choices=("red", "green"), required=True)
    args = parser.parse_args()
    program = assemble(args.source)
    generated = program[:program.rindex(b"sub Main()")] + (HERE / "vod_tristate_fixture.brs").read_bytes()
    with tempfile.TemporaryDirectory(prefix="xpr-vod-tristate-") as temp:
        directory = Path(temp)
        (directory / "manifest").write_text("title=VOD capability probe\nmajor_version=1\n")
        source = directory / "probe.brs"
        source.write_bytes(generated)
        result = subprocess.run([str(args.brs.resolve(strict=True)), "-r", temp, str(source)],
                                cwd=temp, capture_output=True, text=True, timeout=20)
    diagnostics = result.stderr.replace(str(source), "<probe>").replace("probe.brs(", "<probe>(")
    checks = [(kind, json.loads(body)["label"]) for kind, body in
              re.findall(r"(?m)^(PASS|FAIL) (\{.*\})$", result.stdout)]
    footers = re.findall(r"(?m)^FAILURES=\s*(\d+)\s*$", result.stdout)
    print(f"PROGRAM_SHA256={sha256(generated).hexdigest()}\nINTERPRETER_EXIT={result.returncode}")
    print(result.stdout, end="")
    if diagnostics:
        print(diagnostics, end="")
    if args.expected == "red":
        if result.returncode != 0 or " ".join(diagnostics.split()).count(ERROR) != 1 or checks or footers:
            raise SystemExit("Typed Invalid runtime error not reproduced")
        print("SUMMARY red Invalid runtime error; interpreter exit 0")
    else:
        if result.returncode or diagnostics or checks != [("PASS", label) for label in EXPECTED_LABELS] or footers != ["0"]:
            raise SystemExit("Unexpected VOD capability result")
        print("SUMMARY green 3 PASS 0 FAIL")


if __name__ == "__main__":
    main()

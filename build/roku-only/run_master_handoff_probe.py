"""Reproduce el traspaso Live sin transferencia ni Video físico."""

import argparse
from pathlib import Path
import re
import subprocess
import tempfile
from zipfile import ZipFile

from run_candidate_probes import ROKU, routines

HERE = Path(__file__).resolve().parent


def load(source, name):
    if source.is_dir():
        return (source / name).read_bytes()
    with ZipFile(source) as archive:
        return archive.read(name)


def load_named_task(source, current, historical):
    """Selecciona una ruta de la revisión explícita sin aceptar duplicados."""
    if source.is_dir():
        names = [path for path in (current, historical) if (source / path).is_file()]
    else:
        with ZipFile(source) as archive:
            names = [name for name in archive.namelist() if name in (current, historical)]
    if len(names) != 1:
        raise ValueError(f"Missing or ambiguous task source: {current}")
    return load(source, names[0])


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("source", type=Path)
    cli.add_argument("brs", type=Path)
    cli.add_argument("--expected", choices=("red", "green"), required=True)
    args = cli.parse_args()
    proxy = load(args.source, "components/Tasks/68d2f.brs")
    proxy, count = re.subn(rb"(?ms)^function FetchManifest\([^\n]*\n.*?^end function\r?\n", b"", proxy)
    if count != 1:
        raise ValueError("Cannot replace transport boundary")
    player = routines(load(args.source, "components/5ac93.brs"), "OnProxyError")
    parser = load(args.source, "source/b540f.brs")
    fixture = (HERE / "master_handoff_fixture.brs").read_bytes()
    checker = (ROKU / "check_value.brs").read_bytes()
    with tempfile.TemporaryDirectory(prefix="xpr-master-handoff-probe-") as temp:
        stage = Path(temp)
        (stage / "manifest").write_text("title=Live master handoff\nmajor_version=1\n")
        probe = stage / "probe.brs"
        probe.write_bytes(b"\n".join((proxy, player, parser, fixture, checker)))
        result = subprocess.run([str(args.brs.resolve(strict=True)), "-r", temp, str(probe)],
                                check=True, capture_output=True, text=True, timeout=25)
    print(result.stdout, end="")
    checks = re.findall(r"(?m)^(PASS|FAIL) \{", result.stdout)
    failures = 2 if args.expected == "red" else 0
    if result.stderr or len(checks) != 10 or checks.count("FAIL") != failures:
        raise SystemExit(f"Unexpected handoff results: {checks}; {result.stderr}")
    print(f"SUMMARY {args.expected} {len(checks) - failures} PASS {failures} FAIL")


if __name__ == "__main__":
    main()

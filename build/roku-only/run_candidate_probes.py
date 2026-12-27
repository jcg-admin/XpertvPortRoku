"""Ayudas reutilizadas por pruebas de fuentes Roku sin ejecutar red."""

from pathlib import Path
import re
import subprocess
import tempfile

from build_candidate import ROOT

ROKU = ROOT / "tests/roku"


def routines(data, *symbols):
    """Extrae la definición completa de cada función requerida."""
    bodies = []
    for name in symbols:
        pattern = rb"(?m)^(sub|function) " + name.encode() + rb"\([^\n]*\n[\s\S]*?^end \1\r?\n"
        match, = list(re.finditer(pattern, data))
        bodies.append(match[0])
    return b"\n".join(bodies)


def run(brs, name, data, count, diagnostics):
    with tempfile.TemporaryDirectory() as directory:
        work = Path(directory)
        (work / "manifest").write_text("title=Candidate probes\nmajor_version=1\n")
        path = work / "program.brs"
        path.write_bytes(data)
        process = subprocess.run([str(brs), "-r", directory, str(path)], capture_output=True,
                                 text=True, timeout=30, check=True)
    output = process.stdout
    known = "BRIGHTSCRIPT: ERROR: roSGNode.ObserveField: no active host node: (internal):(-1)"
    print(f"SUITE {name}")
    print(output, end="")
    if (len(re.findall(r"(?m)^PASS ", output)) != count or re.search(r"(?m)^FAIL ", output)
            or process.stderr.splitlines() != [known] * diagnostics
            or (name == "routing" and not re.search(r"(?m)^FAILURES=\s*0\s*$", output))):
        raise SystemExit(f"Unexpected probe result: {name} ({process.stderr})")
    print(f"SUMMARY {name} {count} PASS; {diagnostics} known emulator diagnostics")

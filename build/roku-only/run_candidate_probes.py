"""Comprueba arranque y rutas VOD tomando bytecode fuente del ZIP entregado."""

import argparse
from pathlib import Path
import re
import subprocess
import tempfile
from zipfile import ZipFile

from build_candidate import ROOT, named_members, validate
from profile_script_paths import read_archive_script

PLAYER = "components/5ac93.brs"
SCENE = "components/29bd4.brs"
PREFS = "source/19d6e.brs"
ROKU = ROOT / "tests/roku"
CASE_DIR = ROOT / ".agents/workspace/product-characterization/runs/coord-hevc-route-gate"


def routines(data, *symbols):
    """Extrae la definición completa de cada función requerida."""
    bodies = []
    for name in symbols:
        pattern = rb"(?m)^(sub|function) " + name.encode() + rb"\([^\n]*\n[\s\S]*?^end \1\r?\n"
        match, = list(re.finditer(pattern, data))
        bodies.append(match[0])
    return b"\n".join(bodies)


def program_sources(zip_path):
    """Verifica el ZIP y arma pruebas sin Portal, credenciales ni red."""
    with ZipFile(zip_path) as archive, tempfile.TemporaryDirectory() as directory:
        names = named_members(archive)
        archive.extractall(directory)
        validate(Path(directory), names)
        a = read_archive_script(archive, SCENE)
        b = read_archive_script(archive, PLAYER)
        c = read_archive_script(archive, PREFS)
    startup = (ROKU / "fixtures/product-probes/startup-isolated.brs").read_bytes()
    startup = startup.replace(b"m.otaCalls = 1 and m.otaForce = false", b"m.otaCalls = 0")
    startup = routines(a, "init", "PlayStartupIntro", "OnIntroTimeout", "FinishIntro",
                       "TryEnterHome", "ShowHome", "RegisterAccount") + b"\n" + startup
    routes = (CASE_DIR / "doubles.brs").read_bytes()
    routes = routes.replace(routines(routes, "PcBridge_LoadHost"), b"")
    routes = routes.replace(b'"H.265/HEVC", 0, 1)', b'"", 0, 0)')
    routes = routes.replace(b'    print "FAILURES="; m.failures', b'''    m.bridgeSessionHost = "bridge.invalid"
    m.bridgeSid = "stale-session"
    m.bridgeTask = {}
    StopPcBridge()
    check_value("captured host cleared", "", m.bridgeSessionHost)
    check_value("captured session cleared", "", m.bridgeSid)
    check_value("captured task cleared", true, m.bridgeTask = invalid)
    print "FAILURES="; m.failures''')
    routes = (routines(b, "VodVariantScore", "TryStartVod", "StopPcBridge")
              + routines(c, "PcBridge_LoadHost") + (ROKU / "check_value.brs").read_bytes() + routes)
    return startup, routes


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


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("candidate", type=Path)
    cli.add_argument("brs", type=Path)
    args = cli.parse_args()
    brs = args.brs.resolve(strict=True)
    if subprocess.check_output([str(brs), "--version"], text=True).strip() != "0.45.0":
        raise SystemExit("Expected brs 0.45.0")
    startup, routes = program_sources(args.candidate)
    run(brs, "startup", startup, 8, 2)
    run(brs, "routing", routes, 26, 0)


if __name__ == "__main__":
    main()

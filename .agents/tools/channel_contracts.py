"""Prueba la implementación del ZIP candidato en brs sin activar RunProxy."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile
import zipfile

from windows_hls import ROOT, PROXY, BRS, playlist, program, cases

REV = "1d46b107e8f56407f8f8ebdc862860963d17285e"
REL = PROXY.relative_to(PROXY.parents[2]).as_posix()


def scenarios():
    yield from cases()
    initial = playlist([90, 91], 900)
    prior = playlist([90, 91], 0)
    rewind = playlist([1, 2], 0, [1], 15)
    yield "same", [initial]*3, 2, prior
    for i in range(10):
        # Un retraso repetido y un reinicio tienen el mismo prefijo observable.
        retry = playlist([i+1, i+2], i, [i+1], 15)
        yield "same", [retry, [], retry], 2, prior
    resumed = playlist([92], 902)
    yield "same", [rewind, resumed, rewind], 3, playlist([90, 91, 92], 0)
    yield "new", [rewind]*3, 2, playlist([1, 2], 0, [1], 15)
    yield "new", [playlist([3, 5], 2, base=16, gaps=[3])]*3, 4, playlist([1, 2, 3, 5], 0, [1], 15, [3])
    yield "new", [[], [], []], 4, playlist([1, 2, 3, 5], 0, [1], 15, [3])


def run(folder, identity):
    record = json.loads((ROOT / "build/manifests" / identity / "build-manifest.json").read_text())
    package = folder / "Channel.zip"
    digest = hashlib.sha256(package.read_bytes()).hexdigest()
    if digest != record["artifacts"]["Channel.zip"]["sha256"]:
        raise ValueError("Paquete diferente")
    with zipfile.ZipFile(package) as archive:
        source = archive.read(REL)
    if hashlib.sha256(source).hexdigest() != record["sources"][PROXY.relative_to(ROOT).as_posix()]["sha256"]:
        raise ValueError("Fuente diferente")
    tests = list(scenarios())
    with tempfile.TemporaryDirectory() as tmp:
        Path(tmp, "candidate.brs").write_text(program(source.decode(), tests))
        output = subprocess.check_output([BRS, "candidate.brs"], cwd=tmp, text=True, timeout=30)
    prefix, *parts = output.strip().split("@")
    if prefix:
        raise ValueError(prefix)
    for number, ((name, reads, size, expected), part) in enumerate(zip(tests, parts, strict=True), 1):
        stats, *body = part.strip().splitlines()
        if stats != f"{len(reads)}/{size}" or body != expected:
            raise AssertionError((number, name, stats, body, expected))
    print(identity, digest, REL, len(tests), "ventanas correctas")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("profile", choices=["optimized", "diagnostic"])
    parser.add_argument("--candidate", type=Path)
    args = parser.parse_args()
    identity = REV + "-" + args.profile
    run(args.candidate or ROOT / "dist/experimental" / identity, identity)

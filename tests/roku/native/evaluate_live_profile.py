"""Compila en un directorio temporal el perfil aislado derivado de 0004."""
import argparse
from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from provenance import identify

HERE = Path(__file__).resolve().parent
PLAYER = "components/5ac93.brs"


def overlay(source, probe):
    """Añade únicamente los puntos de observación en anclas de la preimagen."""
    for anchor, replacement in (
        (b'    m.video.ObserveField("position", "OnPosition")',
         b'    m.video.ObserveField("position", "OnPosition")\n    XprAttachLiveProbe()'),
        (b'    m.video.control = "play"',
         b'    XprArmLiveProbe(isLive)\n    m.video.control = "play"'),
    ):
        if source.count(anchor) != 1:
            raise ValueError("Unexpected 0004 player hook")
        source = source.replace(anchor, replacement)
    return source + b"\n" + probe


def engineering_manifest(source):
    """Distingue el perfil del ZIP original; preserva las demás propiedades."""
    lines = {b"title": b"XuperTV LAB C06", b"subtitle": b"Perfil de ingenieria 0004",
             b"build_version": b"154"}
    found = []
    out = []
    for line in source.splitlines(keepends=True):
        key = line.partition(b"=")[0]
        if key in lines:
            found.append(key)
            line = key + b"=" + lines[key] + b"\n"
        out.append(line)
    if sorted(found) != sorted(lines):
        raise ValueError("Unexpected 0004 manifest identity")
    return b"".join(out)


def evaluate(path, bsc, brs, output=None):
    """Verifica, compila y prueba; empaqueta sólo a petición y no instala."""
    artifact, original = identify(path, "2.0.54")
    probe = (HERE / "live_profile/observe_live.brs").read_bytes()
    compiler = subprocess.check_output([str(bsc), "--version"], text=True).strip()
    interpreter = subprocess.check_output([str(brs), "--version"], text=True).strip()
    if (compiler, interpreter) != ("0.73.9", "0.45.0"):
        raise ValueError("Unexpected laboratory toolchain")
    with TemporaryDirectory(prefix="xpr-native-live-") as temp, ZipFile(BytesIO(original)) as archive:
        root = Path(temp)
        archive.extractall(root)
        player = root / PLAYER
        player.write_bytes(overlay(archive.read(PLAYER), probe))
        if output is not None:
            (root / "manifest").write_bytes(engineering_manifest(archive.read("manifest")))
        changed = sorted(name for name in archive.namelist()
                         if archive.read(name) != (root / name).read_bytes())
        expected_changes = sorted([PLAYER] + (["manifest"] if output is not None else []))
        if changed != expected_changes:
            raise ValueError("Profile must not change other archive members")
        result = subprocess.run([str(bsc), "--no-project", "--root-dir", ".",
                                 "--create-package=false", "--copy-to-staging=false",
                                 "--deploy=false", "--diagnostic-level=warn", "--noColor"],
                                cwd=root, capture_output=True, check=True, text=True, timeout=45)
        if re.search(r"(?i)\b(?:warning|error)\s+BS\d+", result.stdout + result.stderr):
            raise ValueError(result.stdout + result.stderr)
        overlay_digest = sha256(player.read_bytes()).hexdigest()
        staged = {name: (root / name).read_bytes() for name in archive.namelist()}
    with TemporaryDirectory(prefix="xpr-live-fixture-") as temp:
        root = Path(temp)
        (root / "manifest").write_text("title=Local probe\nmajor_version=1\n")
        outcome = subprocess.run([str(brs), "-r", temp, str(HERE / "live_profile/observe_live.brs"),
                                  str(HERE / "live_profile/fixture.brs"), str(HERE.parent / "check_value.brs")],
                                 capture_output=True, text=True, timeout=25, check=True)
    if (outcome.stderr or outcome.stdout.splitlines()[-1:] != ["FAILURES= 0"]
            or outcome.stdout.count("PASS {") != 16 or "FAIL {" in outcome.stdout):
        raise ValueError(outcome.stdout + outcome.stderr)
    proof = {"archive": artifact, "changed_temporary_members": changed,
            "temporary_player_sha256": overlay_digest, "compiler": compiler,
            "interpreter": interpreter, "fixture_pass": 16,
            "native_execution": "NOT_RUN", "package_generated": output is not None, "installed": False}
    if output is not None:
        if output.name != "XuperTV-Roku-0004-LAB-C06.zip":
            raise ValueError("Engineering archive requires the distinct LAB-C06 filename")
        with ZipFile(output, "x", compression=ZIP_DEFLATED, compresslevel=9) as package:
            for name, data in sorted(staged.items()):
                entry = ZipInfo(name)
                entry.create_system = 3
                entry.external_attr = 0o100644 << 16
                package.writestr(entry, data, compress_type=ZIP_DEFLATED, compresslevel=9)
        with ZipFile(output) as package:
            if package.testzip() is not None or {name: package.read(name) for name in package.namelist()} != staged:
                raise ValueError("Engineering archive differs from the evaluated profile")
        proof.update(version="2.0.154", candidate_sha256=sha256(output.read_bytes()).hexdigest(),
                     candidate_bytes=output.stat().st_size,
                     files={name: sha256(data).hexdigest() for name, data in sorted(staged.items())})
    return proof


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("archive", type=Path)
    cli.add_argument("bsc", type=Path)
    cli.add_argument("brs", type=Path)
    cli.add_argument("--output", type=Path)
    args = cli.parse_args()
    print(json.dumps(evaluate(args.archive, args.bsc.resolve(strict=True),
                              args.brs.resolve(strict=True), args.output), indent=2))

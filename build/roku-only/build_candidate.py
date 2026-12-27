"""Construye el ZIP Roku-only desde objetos Git y el perfil versionado."""

import argparse
import hashlib
import io
import json
from pathlib import Path, PurePosixPath
import re
import shutil
import stat
import subprocess
import tempfile
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[2]
CHANNEL = "XuperTV Roku vmanguangua fixed"
REFERENCE = "XuperTV-vManguangua-fixed.zip"
PATCH = "build/roku-only/channel-profile.patch"
SECOND_PROFILE = "build/roku-only/channel-profile-0002.patch"
HLS_PROFILE = "build/roku-only/channel-profile-0003.patch"
NATIVE_PROFILE = "build/roku-only/channel-profile-0003-native.patch"
CATALOG_RECOVERY = "build/roku-only/catalog-recovery.patch"
LIVE_CONSOLIDATION = (
    "build/roku-only/future-live-watch-overlay.patch",
    "build/roku-only/future-live-proxy-owner-overlay.patch",
    "build/roku-only/future-vod-live-owner-overlay.patch",
    "build/roku-only/future-position-owner-overlay.patch",
)
CONSOLIDATED_IDENTITY = "build/roku-only/channel-identity-0005.patch"
FUTURE_PIN = "27cc5147bb133208c1c690df898219b1dfb3ee8b"
FUTURE_OVERLAYS = tuple("build/roku-only/future-" + name + "-overlay.patch" for name in (
    "video-failover", "vod-codec", "vod-tristate", "live-window-readiness",
    "vod-origin-response", "live-segment-origin", "live-state", "live-opaque-segment",
    "live-media-layout", "subtitle-time", "channel-list",
))
FUTURE_FORBIDDEN = re.compile(rb"XPR_(?:NATIVE|LAB)_|Xpr(?:Live|ObserveLaunch|ArmLive|AttachLive)|LAB[ _-]+C06", re.I)

OMIT = {
    "components/03fa1.brs", "components/DebugScreen.xml", "rsc/intro.mp3",
    "components/Tasks/BridgeTask.brs", "components/Tasks/BridgeTask.xml",
    "components/Tasks/OtaKitTask.brs", "components/Tasks/OtaKitTask.xml",
}
ADD = {"components/Tasks/" + name + extension
       for name in ("TsAudioProxy", "VodDurTask") for extension in (".brs", ".xml")}
ALLOWED = {
    "source": {".brs"}, "components": {".brs", ".xml"}, "images": {".png", ".jpg"},
    "rsc": {".dat", ".json", ".mp3"},
}
PRIVATE = rb"\b(?:127\.\d{1,3}|10\.\d{1,3}|192\.168|172\.(?:1[6-9]|2[0-9]|3[01]))\.\d{1,3}\.\d{1,3}(?=[:/\"\s<]|$)"


OWNED_CHANNEL = "xupertv-roku"
OWNED_OMIT = frozenset(OMIT - {"components/03fa1.brs"} | {
    "components/DebugScreen.brs",
})


def git(*args, cwd=ROOT, **options):
    return subprocess.check_output(["git", *args], cwd=cwd, **options)


def blob(revision, path):
    return git("show", f"{revision}:{path}")


def sha(data):
    return hashlib.sha256(data).hexdigest()


def admitted(name):
    if name == "manifest":
        return True
    path = PurePosixPath(name)
    return (name == path.as_posix() and not path.is_absolute()
            and all(not part.startswith(".") for part in path.parts)
            and path.suffix in ALLOWED.get(path.parts[0], set()))


def named_members(book):
    """Verifica el ZIP antes de usarlo como inventario, nunca como código."""
    names = set()
    for entry in book.infolist():
        name = entry.filename
        if (not admitted(name) or name in names or entry.flag_bits & 1
                or stat.S_ISLNK(entry.external_attr >> 16)):
            raise ValueError(f"Unsafe or duplicate member: {name}")
        names.add(name)
    if book.testzip() is not None:
        raise ValueError("ZIP CRC failed")
    return names


def validate(stage, inventory):
    """Rechaza referencias rotas, herramientas y destinos privados fijos."""
    for path in sorted(inventory):
        data = (stage / path).read_bytes()
        if PurePosixPath(path).suffix not in {".brs", ".xml", ".json"} and path != "manifest":
            continue
        allowed_loopback = {"components/5ac93.brs", "components/Tasks/TsAudioProxy.brs"}
        scan = data.replace(b"127.0.0.1", b"localhost") if path in allowed_loopback else data
        if re.search(PRIVATE, scan) or re.search(rb"-----BEGIN [A-Z ]*PRIVATE KEY-----", data):
            raise ValueError(f"Private literal in {path}")
        if re.search(rb'CreateObject\("roSGNode",\s*"(?:BridgeTask|OtaKitTask)"', data, re.I):
            raise ValueError(f"Prohibited task constructor in {path}")
        for ref in re.findall(rb'pkg:/([a-zA-Z0-9_.\-/]+\.[a-zA-Z0-9]{2,4})(?=["<\s]|$)', data):
            if ref.decode() not in inventory:
                raise ValueError(f"Missing packaged resource in {path}: {ref!r}")
    manifest = (stage / "manifest").read_text(encoding="utf-8")
    version_lines = {line for line in manifest.splitlines() if line.startswith("build_version=")}
    if version_lines not in ({"build_version=50"}, {"build_version=51"}, {"build_version=52"}, {"build_version=53"}, {"build_version=54"}, {"build_version=55"}, {"build_version=56"}):
        raise ValueError("Unknown candidate profile version")
    if version_lines != {"build_version=50"}:
        for name in inventory:
            if name.endswith((".brs", ".xml")) and re.search(
                    r"puente[ -]pc|puente-pc\.exe", (stage / name).read_text(encoding="utf-8"), re.I):
                raise ValueError(f"Desktop instruction left in {name}")
    for line in (*version_lines, "bs_const=CONST_DEBUG=false"):
        if manifest.splitlines().count(line) != 1:
            raise ValueError(f"Invalid candidate manifest: {line}")
    if not (stage / "components/Tasks/XuperTask.xml").is_file():
        raise ValueError("Missing product transport")
    if not {"source/main.brs", "components/MainScene.xml", "manifest"} <= inventory:
        raise ValueError("Missing sideload entrypoint")


def stage_future(stage, inventory):
    """Aplica sólo el lote admitido y conserva el hash de cada parche."""
    from check_future_overlays import BASE, BASE_RECEIPT, PROOF, apply_checked, hashes

    proof = json.loads(blob(BASE_RECEIPT, PROOF))
    if proof["source_revision"] != BASE or hashes(stage, inventory) != proof["files"]:
        raise ValueError("Future profile base differs from the verified source receipt")
    pin = FUTURE_PIN
    patches = [blob(pin, path) for path in FUTURE_OVERLAYS]
    for data in patches:
        apply_checked(stage, data, inventory)
    for name, replacements in {
        "manifest": ((b"subtitle=Candidato Roku-only 0005 (", b"subtitle=Candidato Roku-only 0006 ("),
                     (b"\nbuild_version=55\n", b"\nbuild_version=56\n")),
        "components/SettingsScreen.xml": ((b'text="Candidato Roku-only 0005 ', b'text="Candidato Roku-only 0006 '),),
    }.items():
        path = stage / name
        content = path.read_bytes()
        for before, after in replacements:
            if content.count(before) != 1:
                raise ValueError("Unexpected 0005 identity")
            content = content.replace(before, after)
        path.write_bytes(content)
    for name in inventory:
        if (name == "manifest" or name.endswith((".brs", ".xml"))) and FUTURE_FORBIDDEN.search((stage / name).read_bytes()):
            raise ValueError("Laboratory instrumentation in future product")
    return {path: sha(data) for path, data in zip(FUTURE_OVERLAYS, patches, strict=True)}


def stage_owned_sources(revision, stage):
    """Materializa solamente miembros de ejecución propios del commit exacto."""
    prefix = OWNED_CHANNEL + "/"
    entries = git("ls-tree", "-r", "-z", revision, "--", OWNED_CHANNEL)
    names = set()
    for record in entries.split(b"\0"):
        if not record:
            continue
        metadata, raw_path = record.split(b"\t", 1)
        mode, kind, _ = metadata.split()
        path = raw_path.decode("utf-8")
        if not path.startswith(prefix):
            raise ValueError("Unexpected source tree path")
        name = path.removeprefix(prefix)
        if name in OWNED_OMIT or not (admitted(name) or name == "NOTICE.txt"):
            continue
        if mode != b"100644" or kind != b"blob" or name in names:
            raise ValueError(f"Unsafe or duplicate Git member: {name}")
        names.add(name)

    if not {"manifest", "NOTICE.txt"} <= names:
        raise ValueError("Missing owned manifest or notice")
    for name in sorted(names):
        target = stage / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(blob(revision, prefix + name))
    return names


def prepare_owned_stage(revision, output):
    """Valida el árbol propio; no crea ZIP ni sustituye perfiles registrados."""
    with tempfile.TemporaryDirectory(prefix="xpr-owned-roku-") as tmp:
        staged = Path(tmp)
        inventory = stage_owned_sources(revision, staged)
        validate(staged, inventory)
        shutil.copytree(staged, output)
    return {
        "source_revision": revision,
        "source_tree": OWNED_CHANNEL,
        "files": {name: sha((output / name).read_bytes()) for name in sorted(inventory)},
        "package_generated": False,
        "native": "NOT_RUN",
        "network": False,
    }


def build(revision, output, bsc, profile="0001"):
    """Compara membresía, compila la entrega y construye con metadatos fijos."""
    if profile == "0006":
        git("merge-base", "--is-ancestor", FUTURE_PIN, revision)
    reference = blob(revision, REFERENCE)
    with ZipFile(io.BytesIO(reference)) as book:
        origin = named_members(book)
    expected = origin | ADD
    inventory = expected - OMIT
    exported = git("ls-tree", "-r", "-z", "--name-only", revision, "--", CHANNEL)
    candidates = {path.removeprefix(CHANNEL + "/") for path in
                  exported.decode().split("\0") if path and admitted(path.removeprefix(CHANNEL + "/"))}
    if candidates != expected or OMIT - expected:
        raise ValueError(f"Unexpected runtime inventory: {sorted(candidates ^ expected)}")
    patch = blob(revision, {"0001": PATCH, "0002": SECOND_PROFILE, "0003": HLS_PROFILE, "0003-native": NATIVE_PROFILE, "0003-catalog": HLS_PROFILE, "0004": HLS_PROFILE, "0005": HLS_PROFILE, "0006": HLS_PROFILE}[profile])
    patches = [patch]
    if profile in {"0003-catalog", "0004", "0005", "0006"}:
        patches.append(blob(revision, CATALOG_RECOVERY))
    if profile in {"0005", "0006"}:
        patches.extend(blob(revision, path) for path in (*LIVE_CONSOLIDATION, CONSOLIDATED_IDENTITY))
    with tempfile.TemporaryDirectory(prefix="xpr-roku-only-") as tmp:
        stage = Path(tmp)
        for name in sorted(inventory):
            path = stage / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(blob(revision, f"{CHANNEL}/{name}"))
        for patch_part in patches:
            for changed, before in re.findall(
                    rb"(?m)^diff --git a/([^\n]+) b/[^\n]+\nindex ([a-f0-9]+)\.\.", patch_part):
                observed = subprocess.check_output(
                    ["git", "hash-object", str(stage / changed.decode())], text=True).strip()
                if not observed.startswith(before.decode()):
                    raise ValueError(f"Candidate preimage changed: {changed.decode()}")
            subprocess.run(["git", "apply", "--unidiff-zero", "--whitespace=error", "-"], cwd=stage, input=patch_part, check=True)
        if profile == "0003-native":
            path = stage / "components/5ac93.brs"
            device_tests = blob(revision, "tests/roku/native/device_assertions.brs")
            path.write_bytes(path.read_bytes() + b"\n" + device_tests)
        future_patches = stage_future(stage, inventory) if profile == "0006" else None
        validate(stage, inventory)
        if profile == "0005" and any(b"XPR_NATIVE_" in (stage / name).read_bytes()
                                     for name in inventory if name.endswith(".brs")):
            raise ValueError("Laboratory instrumentation in production candidate")
        wanted_build = {"0001": "50", "0002": "51", "0003": "52", "0003-native": "53", "0003-catalog": "54", "0004": "54", "0005": "55", "0006": "56"}[profile]
        if f"build_version={wanted_build}" not in (stage / "manifest").read_text().splitlines():
            raise ValueError("Package version does not match the selected profile")
        version = subprocess.check_output([str(bsc), "--version"], text=True).strip()
        if version != "0.73.9":
            raise ValueError(f"Unexpected compiler: {version}")
        result = subprocess.run([str(bsc), "--no-project", "--root-dir", ".", "--create-package=false",
                                 "--copy-to-staging=false", "--deploy=false",
                                 "--diagnostic-level=warn", "--noColor"], cwd=stage,
                                capture_output=True, text=True, check=True)
        if result.stderr or re.search(r"\b(?:warning|error) BS\d+", result.stdout, re.I):
            raise ValueError("Candidate compiler diagnostics")
        with ZipFile(output, "x") as book:
            for name in sorted(inventory):
                entry = ZipInfo(name)
                entry.create_system = 3
                entry.external_attr = (stat.S_IFREG | 0o644) << 16
                book.writestr(entry, (stage / name).read_bytes(), ZIP_DEFLATED, 9)
        with ZipFile(output) as book:
            if named_members(book) != inventory:
                raise ValueError("Candidate ZIP inventory changed")
            files = {name: sha(book.read(name)) for name in sorted(inventory)}
    proof = {
        "source_revision": revision, "profile_sha256": sha(b"\n".join(patches)),
        "reference_sha256": sha(reference), "candidate_sha256": sha(output.read_bytes()),
        "candidate_bytes": output.stat().st_size, "files": files, "excluded": sorted(OMIT),
        "brighterscript": version, "node": subprocess.check_output(["node", "--version"], text=True).strip(),
        "compiler_diagnostics": 0, "native": "NOT_RUN", "network": False,
    }
    if future_patches is not None:
        proof["overlay_revision"] = FUTURE_PIN
        proof["ordered_overlays"] = list(future_patches)
        proof["overlay_sha256"] = future_patches
    return proof


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--revision", required=True)
    parser.add_argument("--profile", choices=("0001", "0002", "0003", "0003-native", "0003-catalog", "0004", "0005", "0006"), default="0001")
    parser.add_argument("--bsc", type=Path)
    parser.add_argument("--stage-owned-source", action="store_true")
    parser.add_argument("--proof", required=True, type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if not re.fullmatch("[a-f0-9]{40}", args.revision):
        parser.error("An exact Git commit is required")
    if args.stage_owned_source:
        if args.profile != "0001" or args.bsc is not None:
            parser.error("Owned source staging does not accept a historical profile or compiler")
        proof = prepare_owned_stage(args.revision, args.output.resolve())
    else:
        if args.bsc is None:
            parser.error("--bsc is required for historical package builds")
        proof = build(args.revision, args.output.resolve(), args.bsc.resolve(strict=True), args.profile)
    args.proof.write_text(json.dumps(proof, indent=2) + "\n")


if __name__ == "__main__":
    main()

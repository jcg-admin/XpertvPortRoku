"""Prepara y valida fuentes Roku propias desde un commit exacto, sin paquetes."""

import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[2]
CHANNEL = "XuperTV Roku vmanguangua fixed"
HLS_PROFILE = "build/roku-only/channel-profile-0003.patch"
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
ALLOWED = {
    "source": {".brs"}, "components": {".brs", ".xml"}, "images": {".png", ".jpg"},
    "rsc": {".dat", ".json", ".mp3"},
}
PRIVATE = rb"\b(?:127\.\d{1,3}|10\.\d{1,3}|192\.168|172\.(?:1[6-9]|2[0-9]|3[01]))\.\d{1,3}\.\d{1,3}(?=[:/\"\s<]|$)"


OWNED_CHANNEL = "xupertv-roku"
OWNED_ENTRYPOINT = "source/Main.brs"
LEGACY_ENTRYPOINT = "source/main.brs"
OWNED_VIDEO_LOOPBACK_SITE = (
    b'    url = "http://127.0.0.1:" + PROXY_PORT().ToStr() + "/live.m3u8"'
)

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


def validate(stage, inventory, *, owned=False):
    """Rechaza referencias rotas, herramientas y destinos privados fijos."""
    for path in sorted(inventory):
        data = (stage / path).read_bytes()
        if PurePosixPath(path).suffix not in {".brs", ".xml", ".json"} and path != "manifest":
            continue
        allowed_loopback = {"components/5ac93.brs", "components/Tasks/TsAudioProxy.brs"}
        scan = data.replace(b"127.0.0.1", b"localhost") if path in allowed_loopback else data
        if owned and path == "components/VideoPlayer.brs":
            lines = scan.splitlines(keepends=True)
            sites = [line for line in lines if line.rstrip(b"\r\n") == OWNED_VIDEO_LOOPBACK_SITE]
            if len(sites) == 1:
                scan = b"".join(line.replace(b"127.0.0.1", b"localhost") if line == sites[0] else line
                                for line in lines)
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
    if owned:
        transport = "components/Tasks/PortalRequestTask.xml"
        script = "components/Tasks/PortalRequestTask.brs"
        if not {transport, script} <= inventory:
            raise ValueError("Missing owned product transport")
        node = ET.parse(stage / transport).getroot()
        if (node.tag != "component" or node.get("name") != "PortalRequestTask"
                or node.get("extends") != "Task"
                or not any(child.get("uri") == "pkg:/" + script for child in node.findall("script"))):
            raise ValueError("Invalid owned product transport")
    elif not (stage / "components/Tasks/XuperTask.xml").is_file():
        raise ValueError("Missing product transport")
    entrypoint = OWNED_ENTRYPOINT if owned else LEGACY_ENTRYPOINT
    if {OWNED_ENTRYPOINT, LEGACY_ENTRYPOINT} <= inventory:
        raise ValueError("Ambiguous sideload entrypoint")
    if not {entrypoint, "components/MainScene.xml", "manifest"} <= inventory:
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


def require_owned_scene_components(stage, inventory):
    """No retire el componente de desarrollo dejando un nodo activo sin tipo."""
    scene = ET.parse(stage / "components/MainScene.xml").getroot()
    if scene.find("./children/DebugScreen") is not None and "components/DebugScreen.xml" not in inventory:
        raise ValueError("Missing staged DebugScreen component required by MainScene")


def compose_owned_profile(revision, stage, inventory):
    """Compone capacidades del perfil sin cambiar las reglas de admisión."""
    factory = "source/VideoBridgeFactory.brs"
    if factory in inventory:
        variant = blob(revision, "build/roku-only/profiles/VideoBridgeFactory.brs")
        (stage / factory).write_bytes(variant)
    scene_path = stage / "components/MainScene.xml"
    scene = ET.parse(scene_path)
    children = scene.getroot().find("./children")
    if children is not None:
        developers = children.findall("DebugScreen")
        if developers:
            if len(developers) != 1 or developers[0].get("id") != "debugScreen":
                raise ValueError("Unexpected diagnostic scene composition")
            children.remove(developers[0])
            scene.write(scene_path, encoding="utf-8", xml_declaration=True)


def prepare_owned_stage(revision, output):
    """Valida el árbol propio; no crea ZIP ni sustituye perfiles registrados."""
    with tempfile.TemporaryDirectory(prefix="xpr-owned-roku-") as tmp:
        staged = Path(tmp)
        inventory = stage_owned_sources(revision, staged)
        compose_owned_profile(revision, staged, inventory)
        validate(staged, inventory, owned=True)
        require_owned_scene_components(staged, inventory)
        shutil.copytree(staged, output)
    return {
        "source_revision": revision,
        "source_tree": OWNED_CHANNEL,
        "files": {name: sha((output / name).read_bytes()) for name in sorted(inventory)},
        "package_generated": False,
        "native": "NOT_RUN",
        "network": False,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--revision", required=True)
    parser.add_argument("--stage-owned-source", action="store_true", help=argparse.SUPPRESS)
    parser.add_argument("--proof", required=True, type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if not re.fullmatch("[a-f0-9]{40}", args.revision):
        parser.error("An exact Git commit is required")
    proof = prepare_owned_stage(args.revision, args.output.resolve())
    args.proof.write_text(json.dumps(proof, indent=2) + "\n")


if __name__ == "__main__":
    main()

"""Perfiles Roku históricos y validación estructural compartida."""

import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import subprocess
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

BRIDGE_TASK_STEMS = (
    "components/Tasks/BridgeTask", "components/bridge/BridgeTask",
    "components/VideoPlayer/bridge/BridgeTask",
)
BRIDGE_TASK_MEMBERS = frozenset(
    stem + extension for stem in BRIDGE_TASK_STEMS for extension in (".brs", ".xml")
)
BRIDGE_FACTORY_MEMBERS = frozenset({
    "source/VideoBridgeFactory.brs", "components/VideoPlayer/bridge/VideoBridgeFactory.brs",
})


OMIT = {
    "components/03fa1.brs", "components/DebugScreen.xml", "rsc/intro.mp3",
    "components/Tasks/OtaKitTask.brs", "components/Tasks/OtaKitTask.xml",
} | BRIDGE_TASK_MEMBERS
ALLOWED = {
    "source": {".brs"}, "components": {".brs", ".xml"}, "images": {".png", ".jpg"},
    "rsc": {".dat", ".json", ".mp3"},
}
PRIVATE = rb"\b(?:127\.\d{1,3}|10\.\d{1,3}|192\.168|172\.(?:1[6-9]|2[0-9]|3[01]))\.\d{1,3}\.\d{1,3}(?=[:/\"\s<]|$)"


OWNED_CHANNEL = "xupertv-roku"
OWNED_ENTRYPOINT = "source/Main.brs"
LEGACY_ENTRYPOINT = "source/main.brs"
OWNED_LIVE_LOOPBACK_PATHS = {
    "components/VideoPlayer.brs",
    "components/LiveManifestTransport.brs",
    "components/VideoPlayer/hls/LiveManifestTransport.brs",
}
OWNED_LIVE_LOOPBACK_SITE = (
    b'    url = "http://127.0.0.1:" + PROXY_PORT().ToStr() + "/live.m3u8"'
)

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


def roku_version(stage):
    return roku_version_text((stage / "manifest").read_text(encoding="utf-8"))


def roku_version_text(manifest):
    """Lee el triplete canónico de una declaración ya disponible."""
    keys = ("major_version", "minor_version", "build_version")
    fields = {key: [] for key in keys}
    for line in manifest.splitlines():
        key, separator, value = line.partition("=")
        if separator and key in fields:
            fields[key].append(value)
    if any(len(values) != 1 or not re.fullmatch(r"0|[1-9][0-9]{0,8}", values[0])
           for values in fields.values()):
        raise ValueError("Invalid owned Roku version fields")
    return ".".join(fields[key][0] for key in keys)


def validate(stage, inventory, *, owned=False):
    """Rechaza referencias rotas, herramientas y destinos privados fijos."""
    owned_loopback_seen = False
    for path in sorted(inventory):
        data = (stage / path).read_bytes()
        if PurePosixPath(path).suffix not in {".brs", ".xml", ".json"} and path != "manifest":
            continue
        if owned and re.search(
            rb"hgarpersonal-ops/XpertvPortRoku|\bota_(?:path|gen)\b|(?:cachefs|tmp):/4d91_ota\.dat",
            data, re.IGNORECASE,
        ):
            raise ValueError(f"Legacy OTA dependency in {path}")
        allowed_loopback = {"components/5ac93.brs", "components/Tasks/TsAudioProxy.brs"}
        if owned:
            allowed_loopback.update({"components/playback/audio/TsAudioProxy.brs",
                                     "components/VideoPlayer/audio/TsAudioProxy.brs"})
        scan = data.replace(b"127.0.0.1", b"localhost") if path in allowed_loopback else data
        if owned and path in OWNED_LIVE_LOOPBACK_PATHS:
            lines = scan.splitlines(keepends=True)
            sites = [line for line in lines if line.rstrip(b"\r\n") == OWNED_LIVE_LOOPBACK_SITE]
            if len(sites) == 1 and not owned_loopback_seen:
                owned_loopback_seen = True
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
    if owned:
        roku_version(stage)
    elif version_lines not in ({"build_version=50"}, {"build_version=51"}, {"build_version=52"}, {"build_version=53"}, {"build_version=54"}, {"build_version=55"}, {"build_version=56"}):
        raise ValueError("Unknown candidate profile version")
    if owned or version_lines != {"build_version=50"}:
        for name in inventory:
            if name.endswith((".brs", ".xml")) and re.search(
                    r"puente[ -]pc|puente-pc\.exe", (stage / name).read_text(encoding="utf-8"), re.I):
                raise ValueError(f"Desktop instruction left in {name}")
    for line in (*version_lines, "bs_const=CONST_DEBUG=false"):
        if manifest.splitlines().count(line) != 1:
            raise ValueError(f"Invalid candidate manifest: {line}")
    if owned:
        transport_roots = ("components/Tasks/PortalRequestTask",
                           "components/portal/PortalRequestTask",
                           "components/PortalService/PortalRequestTask")
        present = [stem for stem in transport_roots
                   if any(stem + suffix in inventory for suffix in (".brs", ".xml"))]
        if len(present) > 1:
            raise ValueError("Ambiguous owned product transport")
        if not present:
            raise ValueError("Missing owned product transport")
        transport, script = present[0] + ".xml", present[0] + ".brs"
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
    if (not {entrypoint, "manifest"} <= inventory
            or len({"components/MainScene.xml", "components/MainScene/MainScene.xml"} & inventory) != 1):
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


if __name__ == "__main__":
    raise SystemExit("Use build/roku/prepare_sources.py for the current source profile.")

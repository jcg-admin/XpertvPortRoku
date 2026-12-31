"""Resuelve nombres productivos sin reescribir revisiones o recibos históricos."""
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[3]
MOVES = json.loads((ROOT / "build/roku-only/semantic/runtime_source_moves.json").read_bytes())
COMPONENT_FILES = json.loads((ROOT / "build/roku-only/semantic/component_names.json").read_bytes())["files"]
SOURCE_FILES = json.loads((ROOT / "build/roku-only/semantic/source_names.json").read_bytes())
APP_ROOTS = ("xupertv-roku", "XuperTV Roku vmanguangua fixed")
SPLIT_ROOTS = ("xupertv-app/src", "xupertv-lib/src")
APP_FILES = frozenset({
    "manifest", "NOTICE.txt", "source/Main.brs", "images/icon_focus_hd.png",
    "images/icon_side_hd.png", "images/splash_fhd.jpg", "images/splash_hd.jpg",
})
VIDEO_BRIDGE = "components/VideoPlayer/bridge"
BRIDGE_TASK = VIDEO_BRIDGE + "/BridgeTask.brs"
BRIDGE_XML = VIDEO_BRIDGE + "/BridgeTask.xml"
COMPONENT_LOCATIONS = {
    "source/VideoBridgeFactory.brs": VIDEO_BRIDGE + "/VideoBridgeFactory.brs",
    "components/bridge/BridgeTask.brs": BRIDGE_TASK,
    "components/bridge/BridgeTask.xml": BRIDGE_XML,
    "components/Tasks/BridgeTask.brs": BRIDGE_TASK,
    "components/Tasks/BridgeTask.xml": BRIDGE_XML,
    "components/Tasks/PortalRequestTask.brs": "components/portal/PortalRequestTask.brs",
    "components/Tasks/PortalRequestTask.xml": "components/portal/PortalRequestTask.xml",
    "components/portal/PortalRequestTask.brs": "components/PortalService/PortalRequestTask.brs",
    "components/portal/PortalRequestTask.xml": "components/PortalService/PortalRequestTask.xml",
    **{f"source/{name}.brs": f"components/PortalService/{name}.brs"
       for name in ("PortalApi", "PortalRouting", "PortalAttemptBudget",
                    "PortalRequestCandidates", "PortalResponsePolicy")},
    **{f"source/{name}.brs": f"source/PortalService/{name}.brs"
       for name in ("PortalSessionState", "PortalIdentityHelpers")},
    **{f"components/SettingsScreen.{extension}": f"components/SettingsScreen/SettingsScreen.{extension}"
       for extension in ("brs", "xml")},
    **{f"source/{name}.brs": f"components/SettingsScreen/{name}.brs"
       for name in ("SettingsCodecPresentation", "SettingsOptionNavigation", "SettingsStoragePresentation")},
    "components/DebugScreen.brs": "components/DebugScreen/DebugScreen.brs",
    "components/DebugScreen.xml": "components/DebugScreen/DebugScreen.xml",
    **{f"components/MainScene.{extension}": f"components/MainScene/MainScene.{extension}"
       for extension in ("brs", "xml")},
    "components/PortalRetrySchedule.brs": "components/MainScene/PortalRetrySchedule.brs",
    "source/SceneOverlayNavigation.brs": "components/MainScene/SceneOverlayNavigation.brs",
    "source/WatchPersistenceContext.brs": "source/WatchPersistence/WatchPersistenceContext.brs",
    "components/HomeScreen.brs": "components/HomeScreen/HomeScreen.brs",
    "components/VideoPlayer.brs": "components/VideoPlayer/VideoPlayer.brs",
    "components/Tasks/ManifestProxy.brs": "components/VideoPlayer/hls/ManifestProxy.brs",
    "components/Tasks/CodecProbeTask.brs": "components/HomeScreen/CodecProbeTask/CodecProbeTask.brs",
    "components/Tasks/SubtitleTask.brs": "components/VideoPlayer/subtitles/SubtitleTask.brs",
}


def alternatives(path):
    group = {path}
    edges = (*MOVES.items(), *COMPONENT_FILES.items(), *SOURCE_FILES.items(), *COMPONENT_LOCATIONS.items())
    while True:
        neighbors = {candidate for left, right in edges if left in group or right in group
                     for candidate in (left, right)}
        if neighbors <= group:
            return tuple(sorted(group))
        group.update(neighbors)


def current(root, path):
    selected = [root / name for name in alternatives(path) if (root / name).is_file()]
    if len(selected) != 1:
        raise ValueError(f"Missing or ambiguous product source: {path}")
    return selected[0]


def candidate_paths(path, split):
    names = alternatives(path)
    roots = SPLIT_ROOTS if split else APP_ROOTS
    return tuple(f"{root}/{name}" for root in roots for name in names)


def resolve_product(path, split, exists):
    selected = [name for name in candidate_paths(path, split) if exists(name)]
    if len(selected) != 1:
        raise ValueError(f"Missing or ambiguous product source: {path}")
    if split:
        app, lib = SPLIT_ROOTS
        root, name = next((root, selected[0].removeprefix(root + "/"))
                          for root in (app, lib) if selected[0].startswith(root + "/"))
        if (root == app) != (name in APP_FILES):
            raise ValueError(f"Product source in the wrong split root: {selected[0]}")
    return selected[0]


def split_layout(has_root, exists):
    split = any(has_root(root.split("/")[0]) for root in SPLIT_ROOTS)
    if split:
        if any(has_root(root) for root in APP_ROOTS):
            raise ValueError("Mixed legacy and split Roku sources")
        if not all(has_root(root) for root in SPLIT_ROOTS) or not exists(f"{SPLIT_ROOTS[0]}/manifest"):
            raise ValueError("Incomplete split Roku sources")
    return split


def current_product(repo, path):
    exists = lambda name: (repo / name).is_file()
    split = split_layout(lambda name: (repo / name).exists(), exists)
    return repo / resolve_product(path, split, exists)


def revision_bytes(repo, revision, path, *, split_path=None):
    """Lee la fuente exacta, incluso si la extracción modular cambió su ubicación."""
    roots = (*APP_ROOTS, *(root.split("/")[0] for root in SPLIT_ROOTS))
    entries = set(subprocess.check_output(
        ["git", "-C", str(repo), "ls-tree", "-r", "--name-only", "-z", revision, "--", *roots]
    ).decode().split("\0"))
    split = split_layout(lambda name: any(entry.startswith(name + "/") for entry in entries),
                         entries.__contains__)
    owned_path = split_path if split and split_path is not None else path
    selected = resolve_product(owned_path, split, entries.__contains__)
    return subprocess.check_output(["git", "-C", str(repo), "show", f"{revision}:{selected}"])

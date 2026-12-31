"""Verifica dependencias estáticas SceneGraph desde un corte Git dividido."""

import argparse
import json
from pathlib import PurePosixPath
import re
import subprocess
import xml.etree.ElementTree as ET

from prepare_sources import (
    APP_ROOT, COMPOSED_ROOTS, LIB_ROOT, blob, require_local_commit, runtime_entries,
    BRIDGE_FACTORY_MEMBERS, BRIDGE_TASK_MEMBERS,
)

VIDEO_PLAYER = "components/VideoPlayer/VideoPlayer.xml"
CATALOG_VIEW = "components/CatalogStateView/CatalogStateView"
CATALOG_FILES = {CATALOG_VIEW + ".xml", CATALOG_VIEW + ".brs"}
PORTAL_ROOT = "components/PortalService/"
PORTAL_TASK_XML = PORTAL_ROOT + "PortalRequestTask.xml"
PORTAL_PRIVATE = {PORTAL_ROOT + name + ".brs" for name in (
    "PortalRequestTask", "PortalAttemptBudget", "PortalRequestCandidates", "PortalResponsePolicy"
)}
PORTAL_SHARED = {PORTAL_ROOT + name + ".brs" for name in ("PortalApi", "PortalRouting")}
PORTAL_SHARED |= {"source/PortalService/" + name + ".brs" for name in (
    "PortalIdentityHelpers", "PortalSessionState"
)}
PORTAL_FILES = PORTAL_PRIVATE | PORTAL_SHARED | {PORTAL_TASK_XML}
BRIDGE_ROOT = "components/VideoPlayer/bridge"
BRIDGE_TASK = BRIDGE_ROOT + "/BridgeTask"
FACTORY = BRIDGE_ROOT + "/VideoBridgeFactory.brs"
BRIDGE_FILES = {BRIDGE_TASK + ".brs", BRIDGE_TASK + ".xml", FACTORY}
OBSOLETE_BRIDGE_FILES = (BRIDGE_TASK_MEMBERS | BRIDGE_FACTORY_MEMBERS) - BRIDGE_FILES
SCENE_ROOT = "components/MainScene/"
SCENE_XML = SCENE_ROOT + "MainScene.xml"
LIBRARY_ROOT_XML = "components/LibraryRoot.xml"
SCENE_PRIVATE = {SCENE_ROOT + name + ".brs" for name in (
    "MainScene", "PortalRetrySchedule", "SceneOverlayNavigation",
)}
SCENE_FILES = SCENE_PRIVATE | {SCENE_XML}
SETTINGS_ROOT = "components/SettingsScreen/"
SETTINGS_XML = SETTINGS_ROOT + "SettingsScreen.xml"
SETTINGS_PRIVATE = {SETTINGS_ROOT + name + ".brs" for name in (
    "SettingsScreen", "SettingsCodecPresentation", "SettingsOptionNavigation",
    "SettingsStoragePresentation",
)}
SETTINGS_FILES = SETTINGS_PRIVATE | {SETTINGS_XML}
VISUAL_COMPONENTS = ("FocusFrame", "LoadingIndicator", "DebugScreen")
VISUAL_OWNERS = {
    f"components/{name}/{name}.brs": f"components/{name}/{name}.xml"
    for name in VISUAL_COMPONENTS
}

SEARCH_XML = "components/SearchScreen/SearchScreen.xml"
SEARCH_SCRIPT = "components/SearchScreen/SearchScreen.brs"
SEARCH_ADAPTER = "components/HomeScreen/SearchRequestOwnerAdapter.brs"
SEARCH_REQUEST_XML = "components/SearchScreen/SearchRequestOwner.xml"
SEARCH_REQUEST_SCRIPT = "components/SearchScreen/SearchRequestOwner.brs"
SEARCH_FILES = {SEARCH_XML, SEARCH_SCRIPT, SEARCH_REQUEST_XML, SEARCH_REQUEST_SCRIPT, SEARCH_ADAPTER}
LIVE_XML = "components/LiveScreen/LiveScreen.xml"
LIVE_SCRIPT = "components/LiveScreen/LiveScreen.brs"
LIVE_ADAPTER = "components/HomeScreen/LivePreviewOwnerAdapter.brs"
LIVE_FILES = {LIVE_XML, LIVE_SCRIPT, LIVE_ADAPTER}
DETAIL_XML = "components/VodDetailScreen/VodDetailScreen.xml"
DETAIL_SCRIPT = "components/VodDetailScreen/VodDetailScreen.brs"
DETAIL_ADAPTER = "components/HomeScreen/VodDetailRequestOwnerAdapter.brs"
DETAIL_FILES = {DETAIL_XML, DETAIL_SCRIPT, DETAIL_ADAPTER}
CATALOG_PAGE_XML = "components/CatalogScreen/CatalogScreen.xml"
CATALOG_PAGE_SCRIPT = "components/CatalogScreen/CatalogScreen.brs"
CATALOG_PAGE_ADAPTER = "components/HomeScreen/VodPageRequestOwnerAdapter.brs"
CATALOG_PAGE_FILES = {CATALOG_PAGE_XML, CATALOG_PAGE_SCRIPT, CATALOG_PAGE_ADAPTER}
HOME_XML = "components/HomeScreen/HomeScreen.xml"

WATCH_CONTEXT = "source/WatchPersistence/WatchPersistenceContext.brs"
WATCH_STORE = "source/WatchPersistence/WatchProgressStore.brs"
WATCH_CONSUMERS = {
    WATCH_CONTEXT: {"MainScene", "LibraryRoot", "HomeScreen", "SettingsScreen", "VideoPlayer", "SearchRequestOwner", "LiveScreen", "VodDetailScreen", "CatalogScreen"},
    WATCH_STORE: {"HomeScreen", "VideoPlayer"},
}

# Excepción de fuentes existente, sólo para el recurso visual de arranque.
# Validar su procedencia no prueba que libpkg/pkg se resuelvan en Roku físico.


def pkg_member(uri):
    if not uri.startswith("pkg:/"):
        raise ValueError("Expected a local pkg:/ dependency")
    member = uri.removeprefix("pkg:/")
    if (not re.fullmatch(r"[a-zA-Z0-9_. /-]+", member)
            or any(not part or part in (".", "..") or part.endswith((" ", "."))
                   for part in member.split("/"))):
        raise ValueError("Expected a portable package-relative dependency")
    return member


def regular(table, name):
    return table.get(name) == (b"100644", b"blob")


def verify_component_boundaries(revision):
    """Prueba propiedad de scripts y recursos declarados, no semántica runtime."""
    if not re.fullmatch(r"[0-9a-f]{40}", revision) or revision == "0" * 40:
        raise ValueError("Expected a full Git commit")
    require_local_commit(revision)
    roots, entries = runtime_entries(revision)
    if roots != COMPOSED_ROOTS:
        raise ValueError("Expected the exact split application and library")
    tables = {owner: {} for owner in roots}
    for path, mode, kind in entries:
        owner = next(owner for owner in roots if path.startswith(owner + "/"))
        name = path.removeprefix(owner + "/")
        if name in tables[owner]:
            raise ValueError(f"Duplicate component source path: {name}")
        tables[owner][name] = (mode, kind)
    obsolete = {name.casefold() for name in OBSOLETE_BRIDGE_FILES}
    bridge_names = {name.rsplit("/", 1)[-1].casefold() for name in BRIDGE_FILES}
    for owner, table in tables.items():
        for name in table:
            if name.casefold() in obsolete:
                raise ValueError(f"Obsolete Bridge member: {owner}/{name}")
            if (name.rsplit("/", 1)[-1].casefold() in bridge_names
                    and (owner != LIB_ROOT or name not in BRIDGE_FILES)):
                raise ValueError(f"Misplaced or duplicate Bridge member: {owner}/{name}")
    if any(not regular(tables[LIB_ROOT], name) for name in BRIDGE_FILES | {VIDEO_PLAYER}):
        raise ValueError("Missing regular co-located Bridge or VideoPlayer member")

    catalog_names = {name.rsplit("/", 1)[-1].casefold() for name in CATALOG_FILES}
    for owner, table in tables.items():
        for name in table:
            if (name.rsplit("/", 1)[-1].casefold() in catalog_names
                    and (owner != LIB_ROOT or name not in CATALOG_FILES)):
                raise ValueError(f"Misplaced or duplicate CatalogStateView member: {owner}/{name}")
    if any(not regular(tables[LIB_ROOT], name) for name in CATALOG_FILES):
        raise ValueError("Missing regular CatalogStateView component member")

    portal_names = {name.rsplit("/", 1)[-1].casefold() for name in PORTAL_FILES}
    for owner, table in tables.items():
        for name in table:
            if (name.rsplit("/", 1)[-1].casefold() in portal_names
                    and (owner != LIB_ROOT or name not in PORTAL_FILES)):
                raise ValueError(f"Misplaced or duplicate PortalService member: {owner}/{name}")
    if any(not regular(tables[LIB_ROOT], name) for name in PORTAL_FILES):
        raise ValueError("Missing regular PortalService member")

    scene_names = {name.rsplit("/", 1)[-1].casefold() for name in SCENE_FILES}
    for owner, table in tables.items():
        for name in table:
            if (name.rsplit("/", 1)[-1].casefold() in scene_names
                    and (owner != LIB_ROOT or name not in SCENE_FILES)):
                raise ValueError(f"Misplaced or duplicate MainScene member: {name}")
    if any(not regular(tables[LIB_ROOT], name) for name in SCENE_FILES | {LIBRARY_ROOT_XML}):
        raise ValueError("Missing co-located MainScene member")

    settings_names = {name.rsplit("/", 1)[-1].casefold() for name in SETTINGS_FILES}
    for owner, table in tables.items():
        for name in table:
            if (name.rsplit("/", 1)[-1].casefold() in settings_names
                    and (owner != LIB_ROOT or name not in SETTINGS_FILES)):
                raise ValueError(f"Misplaced or duplicate SettingsScreen member: {name}")
    if any(not regular(tables[LIB_ROOT], name) for name in SETTINGS_FILES):
        raise ValueError("Missing co-located SettingsScreen member")

    for script, declaration in VISUAL_OWNERS.items():
        name = script.rsplit("/", 1)[-1].removesuffix(".brs")
        if not all(regular(tables[LIB_ROOT], path) for path in (script, declaration)):
            raise ValueError(f"Missing co-located {name} component")
        for owner, table in tables.items():
            for path in table:
                if (path.rsplit("/", 1)[-1].casefold() in
                        {f"{name}.brs".casefold(), f"{name}.xml".casefold()}
                        and (owner != LIB_ROOT or path not in (script, declaration))):
                    raise ValueError(f"Misplaced or duplicate {name} component")

    search_names = {path.rsplit("/", 1)[-1].casefold() for path in SEARCH_FILES}
    for owner, table in tables.items():
        for name in table:
            if (name.rsplit("/", 1)[-1].casefold() in search_names
                    and (owner != LIB_ROOT or name not in SEARCH_FILES)):
                raise ValueError(f"Misplaced or duplicate SearchScreen member: {name}")
    if any(not regular(tables[LIB_ROOT], name) for name in SEARCH_FILES):
        raise ValueError("Missing SearchScreen owner member")

    live_names = {path.rsplit("/", 1)[-1].casefold() for path in LIVE_FILES}
    for owner, table in tables.items():
        for name in table:
            if (name.rsplit("/", 1)[-1].casefold() in live_names
                    and (owner != LIB_ROOT or name not in LIVE_FILES)):
                raise ValueError(f"Misplaced or duplicate LiveScreen member: {name}")
    if any(not regular(tables[LIB_ROOT], name) for name in LIVE_FILES):
        raise ValueError("Missing LiveScreen owner member")

    detail_names = {path.rsplit("/", 1)[-1].casefold() for path in DETAIL_FILES}
    for owner, table in tables.items():
        for name in table:
            if (name.rsplit("/", 1)[-1].casefold() in detail_names
                    and (owner != LIB_ROOT or name not in DETAIL_FILES)):
                raise ValueError(f"Misplaced or duplicate VodDetailScreen member: {name}")
    if any(not regular(tables[LIB_ROOT], name) for name in DETAIL_FILES):
        raise ValueError("Missing VodDetailScreen owner member")

    catalog_page_names = {path.rsplit("/", 1)[-1].casefold() for path in CATALOG_PAGE_FILES}
    for owner, table in tables.items():
        for name in table:
            if (name.rsplit("/", 1)[-1].casefold() in catalog_page_names
                    and (owner != LIB_ROOT or name not in CATALOG_PAGE_FILES)):
                raise ValueError(f"Misplaced or duplicate CatalogScreen member: {name}")
    if any(not regular(tables[LIB_ROOT], name) for name in CATALOG_PAGE_FILES):
        raise ValueError("Missing CatalogScreen owner member")

    watch_names = {path.rsplit("/", 1)[-1].casefold() for path in WATCH_CONSUMERS}
    for owner, table in tables.items():
        for name in table:
            if (name.rsplit("/", 1)[-1].casefold() in watch_names
                    and (owner != LIB_ROOT or name not in WATCH_CONSUMERS)):
                raise ValueError(f"Misplaced or duplicate WatchPersistence member: {name}")
    if any(not regular(tables[LIB_ROOT], name) for name in WATCH_CONSUMERS):
        raise ValueError("Missing global WatchPersistence member")
    watch_consumers = {name: set() for name in WATCH_CONSUMERS}

    consumers = {FACTORY: [], BRIDGE_TASK + ".brs": [], CATALOG_VIEW + ".brs": [],
                 **{name: [] for name in PORTAL_PRIVATE}, **{name: [] for name in VISUAL_OWNERS},
                 **{name: [] for name in SETTINGS_PRIVATE}, **{name: [] for name in SCENE_PRIVATE},
                 SEARCH_SCRIPT: [], SEARCH_REQUEST_SCRIPT: [], SEARCH_ADAPTER: [], LIVE_SCRIPT: [], LIVE_ADAPTER: [], DETAIL_SCRIPT: [], DETAIL_ADAPTER: [], CATALOG_PAGE_SCRIPT: [], CATALOG_PAGE_ADAPTER: []}
    counts = {"component_xml": 0, "pkg_scripts": 0, "pkg_assets": 0, "declared_host_assets": 0}
    for owner, table in tables.items():
        component_names = {}
        for name in sorted(table):
            if not name.startswith("components/") or PurePosixPath(name).suffix.lower() != ".xml":
                continue
            if not regular(table, name):
                raise ValueError(f"Expected regular XML component: {owner}/{name}")
            node = ET.fromstring(blob(revision, owner + "/" + name))
            component_name = node.get("name", "")
            if node.tag != "component" or not component_name:
                raise ValueError(f"Expected a named SceneGraph component: {owner}/{name}")
            folded = component_name.casefold()
            if folded in component_names:
                raise ValueError(f"Duplicate SceneGraph component in {owner}: {component_name}")
            component_names[folded] = name
            if owner == LIB_ROOT and (
                (name == BRIDGE_TASK + ".xml" and (component_name != "BridgeTask" or node.get("extends") != "Task"))
                or (name == VIDEO_PLAYER and component_name != "VideoPlayer")
            ):
                raise ValueError(f"Invalid co-located Bridge component declaration: {name}")
            if owner == LIB_ROOT and name == CATALOG_VIEW + ".xml" and (
                    component_name != "CatalogStateView" or node.get("extends") != "Group"):
                raise ValueError("Invalid CatalogStateView component declaration")
            if owner == LIB_ROOT and name == PORTAL_TASK_XML and (
                    component_name != "PortalRequestTask" or node.get("extends") != "Task"):
                raise ValueError("Invalid PortalService task declaration")
            counts["component_xml"] += 1
            scripts = set()
            for child in node.iter():
                if child.tag == "script":
                    member = pkg_member(child.get("uri", ""))
                    if not member.endswith(".brs") or not regular(table, member):
                        raise ValueError(f"Missing local project script: {owner}/{name} -> {member}")
                    if member in scripts:
                        raise ValueError(f"Duplicate local script dependency in {owner}/{name}: {member}")
                    scripts.add(member)
                    counts["pkg_scripts"] += 1
                    if member in consumers:
                        consumers[member].append((owner, name))
                    if member in watch_consumers:
                        watch_consumers[member].add((owner, component_name))
                for key, uri in child.attrib.items():
                    if child.tag == "script" and key == "uri":
                        continue
                    if uri.startswith("pkg:"):
                        member = pkg_member(uri)
                        counts["pkg_assets"] += 1
                        if regular(table, member):
                            continue
                        raise ValueError(f"Missing local project resource: {owner}/{name} -> {member}")
                    if key == "uri" and uri and not uri.startswith(("font:", "theme:")):
                        raise ValueError(f"Expected local static component URI in {owner}/{name}")
    if consumers[FACTORY] != [(LIB_ROOT, VIDEO_PLAYER)]:
        raise ValueError("Expected only the VideoPlayer XML Bridge factory consumer")
    if consumers[BRIDGE_TASK + ".brs"] != [(LIB_ROOT, BRIDGE_TASK + ".xml")]:
        raise ValueError("Expected only the BridgeTask XML task script consumer")
    if consumers[CATALOG_VIEW + ".brs"] != [(LIB_ROOT, CATALOG_VIEW + ".xml")]:
        raise ValueError("Expected only the CatalogStateView XML script consumer")
    for script, declaration in VISUAL_OWNERS.items():
        name = script.rsplit("/", 1)[-1].removesuffix(".brs")
        node = ET.fromstring(blob(revision, LIB_ROOT + "/" + declaration))
        if node.get("name") != name or node.get("extends") != "Group":
            raise ValueError(f"Invalid {name} component declaration")
        if consumers[script] != [(LIB_ROOT, declaration)]:
            raise ValueError(f"Invalid {name} script consumer")
    for declaration, name, base in ((SCENE_XML, "MainScene", "Scene"),
                                    (LIBRARY_ROOT_XML, "LibraryRoot", "Group")):
        scene_node = ET.fromstring(blob(revision, LIB_ROOT + "/" + declaration))
        if scene_node.get("name") != name or scene_node.get("extends") != base:
            raise ValueError(f"Invalid MainScene lifecycle declaration: {declaration}")
    for member in SCENE_PRIVATE:
        if sorted(consumers[member]) != sorted([(LIB_ROOT, SCENE_XML), (LIB_ROOT, LIBRARY_ROOT_XML)]):
            raise ValueError(f"Invalid MainScene lifecycle script consumer: {member}")
    settings_node = ET.fromstring(blob(revision, LIB_ROOT + "/" + SETTINGS_XML))
    if settings_node.get("name") != "SettingsScreen" or settings_node.get("extends") != "Group":
        raise ValueError("Invalid SettingsScreen component declaration")
    for private_member in SETTINGS_PRIVATE:
        if consumers[private_member] != [(LIB_ROOT, SETTINGS_XML)]:
            raise ValueError(f"Invalid SettingsScreen private script consumer: {private_member}")
    for private_member in PORTAL_PRIVATE:
        if consumers[private_member] != [(LIB_ROOT, PORTAL_TASK_XML)]:
            raise ValueError(f"Invalid PortalService private script consumer: {private_member}")
    search_node = ET.fromstring(blob(revision, LIB_ROOT + "/" + SEARCH_XML))
    search_request = ET.fromstring(blob(revision, LIB_ROOT + "/" + SEARCH_REQUEST_XML))
    search_home = ET.fromstring(blob(revision, LIB_ROOT + "/" + HOME_XML))
    search_children = search_home.findall(".//SearchScreen")
    if (search_node.get("name") != "SearchScreen" or search_node.get("extends") != "Group"
            or search_request.get("name") != "SearchRequestOwner" or search_request.get("extends") != "Group"
            or len(search_children) != 1 or search_children[0].get("id") != "searchScreen"):
        raise ValueError("Invalid SearchScreen owner declaration")
    if (consumers[SEARCH_SCRIPT] != [(LIB_ROOT, SEARCH_XML)]
            or consumers[SEARCH_REQUEST_SCRIPT] != [(LIB_ROOT, SEARCH_REQUEST_XML)]
            or consumers[SEARCH_ADAPTER] != [(LIB_ROOT, HOME_XML)]):
        raise ValueError("Invalid SearchScreen script consumer")
    live_node = ET.fromstring(blob(revision, LIB_ROOT + "/" + LIVE_XML))
    home_node = ET.fromstring(blob(revision, LIB_ROOT + "/" + HOME_XML))
    live_children = home_node.findall("./children/LiveScreen")
    if live_node.get("name") != "LiveScreen" or live_node.get("extends") != "Group" or len(live_children) != 1 or live_children[0].get("id") != "liveScreen":
        raise ValueError("Invalid LiveScreen owner declaration")
    if consumers[LIVE_SCRIPT] != [(LIB_ROOT, LIVE_XML)] or consumers[LIVE_ADAPTER] != [(LIB_ROOT, HOME_XML)]:
        raise ValueError("Invalid LiveScreen script consumer")
    detail_node = ET.fromstring(blob(revision, LIB_ROOT + "/" + DETAIL_XML))
    if detail_node.get("name") != "VodDetailScreen" or detail_node.get("extends") != "Group":
        raise ValueError("Invalid VodDetailScreen owner declaration")
    if consumers[DETAIL_SCRIPT] != [(LIB_ROOT, DETAIL_XML)] or consumers[DETAIL_ADAPTER] != [(LIB_ROOT, HOME_XML)]:
        raise ValueError("Invalid VodDetailScreen script consumer")
    catalog_node = ET.fromstring(blob(revision, LIB_ROOT + "/" + CATALOG_PAGE_XML))
    if catalog_node.get("name") != "CatalogScreen" or catalog_node.get("extends") != "Group":
        raise ValueError("Invalid CatalogScreen owner declaration")
    if consumers[CATALOG_PAGE_SCRIPT] != [(LIB_ROOT, CATALOG_PAGE_XML)] or consumers[CATALOG_PAGE_ADAPTER] != [(LIB_ROOT, HOME_XML)]:
        raise ValueError("Invalid CatalogScreen script consumer")
    for member, expected in WATCH_CONSUMERS.items():
        if watch_consumers[member] != {(LIB_ROOT, component) for component in expected}:
            raise ValueError(f"Invalid WatchPersistence script consumers: {member}")
    return {
        "main_scene_boundary": "PASS",
        "watch_persistence_boundary": "PASS",
        "search_screen_boundary": "PASS",
        "live_screen_boundary": "PASS",
        "vod_detail_screen_boundary": "PASS",
        "catalog_screen_boundary": "PASS",
        "settings_boundary": "PASS",
        "visual_component_boundary": "PASS",
        "portal_service_boundary": "PASS",
        "catalog_state_boundary": "PASS",
        "source_revision": revision,
        "bridge_boundary": "PASS",
        **counts,
        "runtime": "NOT_RUN",
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--revision", required=True)
    args = parser.parse_args()
    try:
        report = verify_component_boundaries(args.revision)
    except (ValueError, OSError, ET.ParseError, subprocess.CalledProcessError) as error:
        raise SystemExit(f"SceneGraph boundary denied: {error}") from error
    print(json.dumps(report, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()

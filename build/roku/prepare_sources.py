"""Prepara fuentes Roku propias desde Git, sin construir un paquete."""

import argparse
import json
from pathlib import Path
import os
import re
import shutil
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "roku-only"))
from build_candidate import (  # noqa: E402
    BRIDGE_FACTORY_MEMBERS, BRIDGE_TASK_MEMBERS,
    OMIT, OWNED_CHANNEL, ROOT, admitted, roku_version, sha, validate,
)


OWNED_OMIT = frozenset(OMIT - {"components/03fa1.brs"} | {
    "components/DebugScreen.brs",
    "components/DebugScreen/DebugScreen.brs",
    "components/DebugScreen/DebugScreen.xml",
})


SCENE_XML_ALIASES = ("components/MainScene.xml", "components/MainScene/MainScene.xml")
SCENE_SCRIPT_ALIASES = tuple(path.removesuffix(".xml") + ".brs" for path in SCENE_XML_ALIASES)


def scene_member(members, aliases=SCENE_XML_ALIASES):
    """Resuelve un dueño de escena exacto; no mezcla layouts ni elige duplicados."""
    allowed = {path.casefold() for path in aliases}
    if any(path.casefold() in allowed and path not in aliases for path in members):
        raise ValueError("Incorrectly cased MainScene member")
    present = [path for path in aliases if path in members]
    if len(present) != 1:
        raise ValueError("Ambiguous MainScene member" if present else "Missing MainScene member")
    return present[0]


APP_ROOT = "xupertv-app/src"
LIB_ROOT = "xupertv-lib/src"
COMPOSED_ROOTS = (APP_ROOT, LIB_ROOT)
APP_MEMBERS = frozenset({
    "manifest", "NOTICE.txt", "source/Main.brs",
    "images/icon_focus_hd.png", "images/icon_side_hd.png",
    "images/splash_hd.jpg", "images/splash_fhd.jpg",
})
APP_BOOTSTRAP_PAIR = frozenset({
    "components/BootstrapScene/BootstrapScene.brs",
    "components/BootstrapScene/BootstrapScene.xml",
})
APP_ALLOWED_MEMBERS = APP_MEMBERS | APP_BOOTSTRAP_PAIR
APP_IDENTITIES = {name.casefold(): name for name in APP_ALLOWED_MEMBERS}
DEVELOPMENT_OMIT = frozenset({"rsc/intro.mp3", "components/Tasks/OtaKitTask.brs",
                              "components/Tasks/OtaKitTask.xml"})


def git(*args):
    """Lee sólo objetos de este repositorio local, sin reemplazos ni fetch."""
    env = {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
    env.update(GIT_NO_REPLACE_OBJECTS="1", GIT_NO_LAZY_FETCH="1", GIT_TERMINAL_PROMPT="0")
    return subprocess.check_output(
        ["git", "-c", "protocol.allow=never", *args], cwd=ROOT, env=env,
        stderr=subprocess.PIPE,
    )


def blob(revision, path):
    return git("show", f"{revision}:{path}")


def require_local_commit(revision):
    """Impide que una identidad de árbol, etiqueta o blob figure como commit."""
    try:
        if (git("cat-file", "-t", revision).strip() == b"commit"
                and git("rev-parse", "--verify", "--end-of-options",
                        revision + "^{commit}").strip() == revision.encode("ascii")):
            return
    except subprocess.CalledProcessError:
        pass
    raise ValueError("Expected the exact local Git commit")


def runtime_entries(revision):
    """Distingue una raíz histórica de las dos raíces físicas actuales."""
    roots = (OWNED_CHANNEL, "xupertv-app", "xupertv-lib")
    entries = {name: [] for name in roots}
    for entry in git("ls-tree", "-r", "-z", revision, "--", *roots).split(b"\0"):
        if not entry:
            continue
        metadata, raw_path = entry.split(b"\t", 1)
        mode, kind, _ = metadata.split()
        path = raw_path.decode("utf-8")
        outer = path.partition("/")[0]
        if outer not in entries:
            raise ValueError("Unexpected source tree path")
        entries[outer].append((path, mode, kind))
    if entries[OWNED_CHANNEL] and any(entries[name] for name in roots[1:]):
        raise ValueError("Mixed historical and composed source roots")
    if not any(entries[name] for name in roots[1:]):
        return (OWNED_CHANNEL,), entries[OWNED_CHANNEL]
    source = [
        [entry for entry in entries[root.split("/")[0]] if entry[0].startswith(root + "/")]
        for root in COMPOSED_ROOTS
    ]
    if not all(source):
        raise ValueError("Expected both composed source roots")
    return COMPOSED_ROOTS, source[0] + source[1]


def remember_portable_member(name, identities):
    """Rechaza nombres de archivo y directorio ambiguos aun sobre Linux."""
    parts = name.split("/")
    if any(part.endswith((".", " ")) or any(mark in part for mark in '\\:*?"<>|')
           or any(ord(char) < 32 for char in part) for part in parts):
        raise ValueError(f"Unsafe composed Git member: {name}")
    for length in range(1, len(parts) + 1):
        key = "/".join(parts[:length])
        is_file = length == len(parts)
        previous = identities.setdefault(key.casefold(), (key, is_file))
        if previous != (key, is_file):
            raise ValueError(f"Composed source overlap: {name}")


def bridge_factory_member(names):
    """Resuelve un dueño de Bridge antes de aplicar omisiones de perfil."""
    bridge_files = BRIDGE_FACTORY_MEMBERS | BRIDGE_TASK_MEMBERS
    basenames = {name.rsplit("/", 1)[-1].casefold() for name in bridge_files}
    found = set()
    for name in names:
        if name.rsplit("/", 1)[-1].casefold() not in basenames or not admitted(name):
            continue
        if name not in bridge_files or name in found:
            raise ValueError(f"Ambiguous or misplaced Bridge member: {name}")
        found.add(name)
    factories = found & BRIDGE_FACTORY_MEMBERS
    task_stems = {name.rsplit(".", 1)[0] for name in found & BRIDGE_TASK_MEMBERS}
    if len(factories) > 1 or len(task_stems) > 1:
        raise ValueError("Ambiguous or misplaced Bridge ownership")
    return next(iter(factories), None)


def project_flat_replay_entry(entry):
    """Revierte sólo la línea exacta acordada con la validación Bootstrap."""
    site = rb'^([ \t]*scene = screen\.CreateScene\()"BootstrapScene"(\)[ \t]*)(?=\r?$)'
    error = "Expected one exact canonical BootstrapScene creation site"
    try:
        entry.decode("utf-8")
    except UnicodeDecodeError as invalid:
        raise ValueError(error) from invalid
    if (len(re.findall(site, entry, re.M)) != 1
            or len(re.findall(rb"\bCreateScene\b", entry, re.I)) != 1):
        raise ValueError(error)
    return re.sub(site, rb'\g<1>"MainScene"\g<2>', entry, count=1, flags=re.M)


def stage_owned_sources(revision, stage, *, development=False, flat_replay=False):
    """Combina sólo miembros admitidos del commit exacto."""
    roots, entries = runtime_entries(revision)
    composed = roots == COMPOSED_ROOTS
    selected = {}
    names = []
    identities = {}
    descriptor = None
    omit = DEVELOPMENT_OMIT if development else OWNED_OMIT
    for path, mode, kind in entries:
        root = next((prefix for prefix in roots if path.startswith(prefix + "/")), None)
        if root is None:
            raise ValueError("Unexpected source tree path")
        name = path.removeprefix(root + "/")
        names.append(name)
        is_descriptor = composed and root == LIB_ROOT and name == "manifest"
        if composed and name.casefold() in APP_IDENTITIES and not is_descriptor:
            if root != APP_ROOT or APP_IDENTITIES[name.casefold()] != name:
                raise ValueError(f"Incorrect composed source owner or case: {name}")
        if not is_descriptor and (name in omit or not (admitted(name) or name == "NOTICE.txt")):
            continue
        if mode != b"100644" or kind != b"blob" or name in selected and not is_descriptor:
            raise ValueError(f"Unsafe or duplicate Git member: {name}")
        if is_descriptor:
            if descriptor is not None:
                raise ValueError("Duplicate library version descriptor")
            descriptor = path
            continue
        if composed:
            if root == APP_ROOT and name not in APP_ALLOWED_MEMBERS:
                raise ValueError(f"Incorrect composed source owner: {name}")
            remember_portable_member(name, identities)
        selected[name] = path

    bridge_factory_member(names)
    required = APP_MEMBERS if composed else {"manifest", "NOTICE.txt"}
    if not required <= selected.keys():
        raise ValueError("Missing owned manifest or notice or composed application member")
    bootstrap_members = APP_BOOTSTRAP_PAIR & selected.keys()
    if composed and bootstrap_members and bootstrap_members != APP_BOOTSTRAP_PAIR:
        raise ValueError("Incomplete app bootstrap pair")
    if composed and not development:
        entry = blob(revision, selected["source/Main.brs"])
        if re.search(rb'\bCreateScene[ \t]*\([ \t]*"BootstrapScene"[ \t]*\)', entry, re.I):
            raise ValueError("Embedded BootstrapScene entry cannot be staged by the flat owned profile")
        for member in bootstrap_members:
            del selected[member]
    if composed and descriptor is None:
        raise ValueError("Missing composed library manifest")
    projected_entry = None
    projection = None
    if flat_replay:
        scene_path = selected.get(scene_member(selected))
        if not development or not composed or bootstrap_members != APP_BOOTSTRAP_PAIR or not scene_path:
            raise ValueError("Flat replay requires the split bootstrap pair and legacy MainScene Scene")
        scene = ET.fromstring(blob(revision, scene_path))
        if scene.tag != "component" or scene.get("name") != "MainScene" or scene.get("extends") != "Scene":
            raise ValueError("Flat replay requires the exact legacy MainScene Scene")
        tracked_entry = blob(revision, selected["source/Main.brs"])
        projected_entry = project_flat_replay_entry(tracked_entry)
        projection = {
            "tracked_scene": "BootstrapScene", "staged_scene": "MainScene",
            "tracked_sha256": sha(tracked_entry), "staged_sha256": sha(projected_entry),
        }
    for name, origin in sorted(selected.items()):
        target = stage / name
        target.parent.mkdir(parents=True, exist_ok=True)
        data = projected_entry if name == "source/Main.brs" and projected_entry is not None else blob(revision, origin)
        target.write_bytes(data)
    if descriptor is not None:
        with tempfile.TemporaryDirectory(prefix="xpr-library-version-") as directory:
            library = Path(directory)
            (library / "manifest").write_bytes(blob(revision, descriptor))
            if roku_version(library) != roku_version(stage):
                raise ValueError("Library descriptor version differs from application")
    return set(selected), roots, projection


def scene_ui_paths(stage, inventory):
    """Ubica sólo los dos dueños de los hijos de interfaz, si están admitidos."""
    yield stage / scene_member({name for name in SCENE_XML_ALIASES if (stage / name).is_file()})
    if "components/LibraryRoot.xml" in inventory:
        yield stage / "components/LibraryRoot.xml"


def require_owned_scene_components(stage, inventory):
    """No retire el componente de desarrollo dejando un nodo activo sin tipo."""
    for path in scene_ui_paths(stage, inventory):
        scene = ET.parse(path).getroot()
        if scene.find("./children/DebugScreen") is not None and sum(
                name in inventory for name in ("components/DebugScreen.xml",
                                               "components/DebugScreen/DebugScreen.xml")) != 1:
            raise ValueError(f"Missing staged DebugScreen component required by {path.stem}")


def compose_owned_profile(revision, stage, inventory):
    """Compone capacidades del perfil sin cambiar las reglas de admisión."""
    factory = bridge_factory_member(inventory)
    if factory is not None:
        variant = blob(revision, "build/roku-only/profiles/VideoBridgeFactory.brs")
        (stage / factory).write_bytes(variant)
    for scene_path in scene_ui_paths(stage, inventory):
        scene = ET.parse(scene_path)
        children = scene.getroot().find("./children")
        if children is not None:
            developers = children.findall("DebugScreen")
            if developers:
                if len(developers) != 1 or developers[0].get("id") != "debugScreen":
                    raise ValueError("Unexpected diagnostic scene composition")
                children.remove(developers[0])
                # Un flujo binario conserva LF incluso cuando el anfitrión usa CRLF.
                with scene_path.open("wb") as target:
                    scene.write(target, encoding="utf-8", xml_declaration=True)


def prepare_owned_stage(revision, output, *, development=False, flat_replay=False):
    """Valida el árbol propio; no crea ZIP ni sustituye perfiles registrados."""
    development = development or flat_replay
    with tempfile.TemporaryDirectory(prefix="xpr-owned-roku-") as tmp:
        staged = Path(tmp)
        inventory, roots, projection = stage_owned_sources(
            revision, staged, development=development, flat_replay=flat_replay,
        )
        if development:
            if not {"source/Main.brs", scene_member(inventory)} <= inventory:
                raise ValueError("Missing development entrypoint")
            roku_version(staged)
        else:
            compose_owned_profile(revision, staged, inventory)
            validate(staged, inventory, owned=True)
        require_owned_scene_components(staged, inventory)
        shutil.copytree(staged, output)
    report = {
        "source_revision": revision,
        "source_tree": "composed-roku" if roots == COMPOSED_ROOTS else OWNED_CHANNEL,
        "version": roku_version(output),
        "files": {name: sha((output / name).read_bytes()) for name in sorted(inventory)},
        "package_generated": False,
        "native": "NOT_RUN",
        "network": False,
    }
    if roots == COMPOSED_ROOTS:
        report["source_roots"] = list(roots)
    if development:
        report["source_profile"] = "development-flat-replay" if flat_replay else "development"
    if projection is not None:
        report["entry_projection"] = projection
    return report


def output_paths(output, proof):
    """Exige dos destinos nuevos, directos y sin relación de contención."""
    output, proof = output.absolute(), proof.absolute()
    if any(path.resolve() != path for path in (output, proof)):
        raise ValueError("Indirect source or receipt destination")
    if output.is_relative_to(proof) or proof.is_relative_to(output):
        raise ValueError("Source and receipt destinations must be separate")
    if output.exists() or proof.exists():
        raise FileExistsError("Source or receipt destination already exists")
    return output, proof


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--revision", required=True)
    parser.add_argument("--stage-owned-source", action="store_true", help=argparse.SUPPRESS)
    parser.add_argument("--profile", choices=("owned-roku", "development", "development-flat-replay"), default="owned-roku")
    parser.add_argument("--proof", required=True, type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if not re.fullmatch("[a-f0-9]{40}", args.revision):
        parser.error("An exact Git commit is required")
    try:
        require_local_commit(args.revision)
        output, proof = output_paths(args.output, args.proof)
        receipt = proof.open("x", encoding="utf-8", newline="\n")
    except (OSError, ValueError, RuntimeError) as error:
        parser.error(str(error))
    try:
        with receipt:
            report = prepare_owned_stage(
                args.revision, output, development=args.profile == "development",
                flat_replay=args.profile == "development-flat-replay",
            )
            receipt.write(json.dumps(report, indent=2) + "\n")
    except BaseException:
        proof.unlink(missing_ok=True)
        raise


if __name__ == "__main__":
    main()

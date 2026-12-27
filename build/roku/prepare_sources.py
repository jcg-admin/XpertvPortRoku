"""Prepara fuentes Roku propias desde Git, sin construir un paquete."""

import argparse
import json
from pathlib import Path
import re
import shutil
import sys
import tempfile
import xml.etree.ElementTree as ET

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "roku-only"))
from build_candidate import OMIT, OWNED_CHANNEL, admitted, blob, git, sha, validate  # noqa: E402


OWNED_OMIT = frozenset(OMIT - {"components/03fa1.brs"} | {
    "components/DebugScreen.brs",
})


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

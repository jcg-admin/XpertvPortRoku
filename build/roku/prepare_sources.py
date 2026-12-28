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
    OMIT, OWNED_CHANNEL, ROOT, admitted, roku_version, sha, validate,
)


OWNED_OMIT = frozenset(OMIT - {"components/03fa1.brs"} | {
    "components/DebugScreen.brs",
})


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
            # Un flujo binario conserva LF incluso cuando el anfitrión usa CRLF.
            with scene_path.open("wb") as target:
                scene.write(target, encoding="utf-8", xml_declaration=True)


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
        "version": roku_version(output),
        "files": {name: sha((output / name).read_bytes()) for name in sorted(inventory)},
        "package_generated": False,
        "native": "NOT_RUN",
        "network": False,
    }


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
            report = prepare_owned_stage(args.revision, output)
            receipt.write(json.dumps(report, indent=2) + "\n")
    except BaseException:
        proof.unlink(missing_ok=True)
        raise


if __name__ == "__main__":
    main()

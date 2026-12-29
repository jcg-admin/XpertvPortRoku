"""Vincula dos validaciones independientes con una composición local de fuentes."""

import argparse
import json
import os
import re
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

from prepare_sources import (
    COMPOSED_ROOTS, ROOT, blob, prepare_owned_stage, require_local_commit,
    roku_version, sha,
)


def bind(revision, compiled, composed, manifests):
    """Comprueba correspondencia; no autentica recibos externos."""
    roles = tuple(path.split("/")[0] for path in COMPOSED_ROOTS)
    projects = compiled["projects"]
    if (compiled["scope"] != "independent_roku_project_source_compile"
            or compiled["source_revision"] != revision
            or tuple(sorted(part["project"] for part in projects)) != roles):
        raise ValueError("Independent compile revision or project roles differ")
    for part in projects:
        _, digest = manifests[part["project"]]
        if (part["source_revision"] != revision or part["manifest_sha256"] != digest
                or part["compile"] != "PASS" or part["physical"] != "NOT_RUN"
                or any(part[flag] is not False
                       for flag in ("package_generated", "staging_written", "deploy"))):
            raise ValueError("Independent project evidence differs from exact manifest or scope")
    version, app_digest = manifests[roles[0]]
    if (composed["source_revision"] != revision or composed["source_profile"] != "development"
            or composed["source_tree"] != "composed-roku"
            or tuple(composed["source_roots"]) != COMPOSED_ROOTS
            or composed["version"] != version or manifests[roles[1]][0] != version
            or composed["files"]["manifest"] != app_digest
            or composed["native"] != "NOT_RUN"
            or any(composed[flag] is not False for flag in ("package_generated", "network"))):
        raise ValueError("Development composition differs from exact project evidence")
    return {
        "scope": "linked_roku_source_validation",
        "source_revision": revision,
        "version": version,
        "independent_compile": compiled,
        "project_manifests": {
            role: {"version": release, "sha256": digest}
            for role, (release, digest) in manifests.items()
        },
        "development_composition": composed,
        "runtime": "NOT_RUN",
        "package_generated": False,
    }


def source_node_environment():
    """Usa el entorno sin inyecciones de arranque de Node."""
    return {key: value for key, value in os.environ.items()
            if key.upper() not in {"NODE_OPTIONS", "NODE_PATH"}}


def compile_local_receipt(revision, node, toolchain, selection, *, bootstrap_identity=False):
    """Invoca únicamente los perfiles de compilación local conocidos."""
    if selection not in ("--independent-revision", "--bootstrap-revision", "--library-revision"):
        raise ValueError("Unknown source compile selection")
    if not node.is_absolute() or not node.is_file():
        raise ValueError("Pass the absolute path to the pinned Node executable")
    if bootstrap_identity and selection != "--bootstrap-revision":
        raise ValueError("Bootstrap identity requires bootstrap source selection")
    compiler = ROOT / "build/roku/compile_sources.mjs"
    process = subprocess.run(
        [str(node), str(compiler), "--toolchain", str(toolchain.resolve()), selection, revision,
         *(["--bootstrap-entry-identity"] if bootstrap_identity else [])],
        cwd=ROOT, stdout=subprocess.PIPE, check=True, timeout=240,
        env=source_node_environment(),
    )
    return json.loads(process.stdout)


def prove(revision, node, toolchain):
    """Genera todos los recibos localmente con entradas del mismo commit."""
    if not re.fullmatch(r"[a-f0-9]{40}", revision):
        raise ValueError("An exact Git commit is required")
    require_local_commit(revision)
    if not node.is_absolute() or not node.is_file():
        raise ValueError("Pass the absolute path to the pinned Node executable")
    with TemporaryDirectory(prefix="xpr-roku-linked-source-") as directory:
        work = Path(directory)
        output = work / "runtime"
        composed = prepare_owned_stage(revision, output, development=True)
        manifests = {}
        for source in COMPOSED_ROOTS:
            role = source.split("/")[0]
            data = blob(revision, source + "/manifest")
            manifest_dir = work / role
            manifest_dir.mkdir()
            (manifest_dir / "manifest").write_bytes(data)
            manifests[role] = roku_version(manifest_dir), sha(data)
        compiled = compile_local_receipt(revision, node, toolchain, "--independent-revision")
        return bind(revision, compiled, composed, manifests)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--revision", required=True)
    parser.add_argument("--node", required=True, type=Path)
    parser.add_argument("--toolchain", required=True, type=Path)
    args = parser.parse_args()
    try:
        report = prove(args.revision, args.node, args.toolchain)
    except (KeyError, TypeError, ValueError, OSError, subprocess.SubprocessError) as error:
        parser.error(str(error))
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()

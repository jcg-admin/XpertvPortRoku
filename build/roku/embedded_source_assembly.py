"""Modela el ensamble de fuentes para el perfil embebido, con datos sintéticos."""

import argparse
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from bind_source_proof import source_node_environment
from embedded_archive_guard import HOST_MEMBERS, NESTED_BLOCKED, NESTED_REQUIRED, NESTED_ROOT, require_nested_members
from embedded_library import LIBRARY_ROLE, LIBRARY_URI, plan_embedded_library
from library_provider import MANIFEST_PATH, ROOT_PATH
from embedded_source_preflight import prove_embedded_sources, require_host_entry_mode
from prepare_sources import (
    APP_MEMBERS, APP_ROOT, LIB_ROOT, ROOT, admitted, blob, bridge_factory_member, compose_owned_profile,
    remember_portable_member, runtime_entries, sha, scene_member, SCENE_SCRIPT_ALIASES,
)
from build_candidate import roku_version_text


MAIN = "source/Main.brs"
FIXTURE_PAYLOAD = b"XPR opaque embedded library simulation; not a ZIP."
ENTRY_TRANSFORM = (
    'import { readFileSync } from "node:fs";'
    'import { bootstrapEntry } from "./build/roku/compile_sources.mjs";'
    'process.stdout.write(bootstrapEntry(readFileSync(0), process.argv[1] === "identity"));'
)


def assemble_source_members(members, compiled_entry, payload, receipt, host,
                            *, revision, version, expected_sha256, bootstrap_identity=False):
    """Aplica el traspaso a un mapa en memoria, sin escribir ni autenticar ZIP."""
    require_host_entry_mode(host, bootstrap_identity)
    tracked_main = members.get(MAIN)
    if (not isinstance(tracked_main, bytes) or "manifest" not in members
            or host.get("source_revision") != revision or host.get("project") != "xupertv-app"
            or host.get("entry_scene") != "BootstrapScene" or host.get("compile") != "PASS"
            or host.get("runtime") != "NOT_RUN" or host.get("package_generated") is not False
            or host.get("library_archive_present") is not False
            or host.get("tracked_main_sha256") != sha(tracked_main)
            or not isinstance(compiled_entry, bytes)
            or host.get("compiled_main_sha256") != sha(compiled_entry)
            or (compiled_entry == tracked_main) != bootstrap_identity):
        raise ValueError("Embedded assembly does not match the verified bootstrap entry")
    library = plan_embedded_library(
        payload, receipt, expected_revision=revision, expected_version=version,
        expected_sha256=expected_sha256, app_members=members,
    )
    return dict(sorted({**members, MAIN: compiled_entry, library.member: library.payload}.items()))


def inventory_bytes(members):
    """Proyecta una tabla reproducible sin guardar contenido ni artefactos."""
    return {name: {"bytes": len(data), "sha256": sha(data)} for name, data in sorted(members.items())}


def project_library_sources(revision, entries):
    """Proyecta sólo las fuentes de la biblioteca bajo la política propia."""
    members, portable = {}, {}
    names = []
    entries = tuple(entries)
    wrapper = scene_member({path.removeprefix(LIB_ROOT + "/") for path, _, _ in entries
                            if path.startswith(LIB_ROOT + "/")})
    wrapper_bytes = None
    reserved = {name.casefold(): name for name in NESTED_REQUIRED | NESTED_BLOCKED | set(SCENE_SCRIPT_ALIASES)}
    app_only = {name.casefold() for name in APP_MEMBERS - {"manifest"}}
    for path, mode, kind in entries:
        if not path.startswith(LIB_ROOT + "/"):
            continue
        name = path.removeprefix(LIB_ROOT + "/")
        names.append(name)
        folded = name.casefold()
        if folded in app_only or (folded in reserved and reserved[folded] != name):
            raise ValueError("Misplaced or incorrectly cased embedded library member")
        if name != wrapper and (not admitted(name) or name in NESTED_BLOCKED):
            continue
        if (mode, kind) != (b"100644", b"blob") or name in members:
            raise ValueError("Expected regular unique embedded library sources")
        remember_portable_member(name, portable)
        data = blob(revision, path)
        if name == wrapper:
            if wrapper_bytes is not None:
                raise ValueError("Duplicate transitional Scene declaration")
            wrapper_bytes = data
        else:
            members[name] = data
    require_nested_members(members)
    if wrapper_bytes is None or scene_member(members, SCENE_SCRIPT_ALIASES) != wrapper.removesuffix(".xml") + ".brs":
        raise ValueError("Missing required embedded library source inputs")

    # Reutiliza exactamente el filtro owned de XML y el factory sin Bridge.
    factory = bridge_factory_member(names)
    transformed = {NESTED_ROOT}
    if factory in members:
        transformed.add(factory)
    with TemporaryDirectory(prefix="xpr-embedded-library-source-") as directory:
        root = Path(directory)
        for name, data in {**{name: members[name] for name in transformed}, wrapper: wrapper_bytes}.items():
            path = root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
        compose_owned_profile(revision, root, transformed)
        for name in transformed:
            members[name] = (root / name).read_bytes()
    return dict(sorted(members.items()))


def _verified_projected_library(revision, plan):
    """Coteja un plan de fuentes con la biblioteca proyectada del Git exacto."""
    if (not isinstance(plan, dict) or plan.get("scope") != "roku_embedded_source_assembly_simulation"
            or plan.get("source_revision") != revision):
        raise ValueError("Projected library plan scope or revision differs")
    inventories = plan.get("planned_source_inventories")
    if not isinstance(inventories, dict) or not isinstance(inventories.get("xupertv-lib"), dict):
        raise ValueError("Missing projected library source inventory")
    _, entries = runtime_entries(revision)
    members = project_library_sources(revision, entries)
    observed = inventory_bytes(members)
    if inventories["xupertv-lib"] != observed:
        raise ValueError("Projected library source inventory differs")
    provider = {MANIFEST_PATH: observed["manifest"]["sha256"],
                ROOT_PATH: observed[NESTED_ROOT]["sha256"]}
    if plan.get("planned_library_provider_files") != provider:
        raise ValueError("Projected library provider files differ")
    version = roku_version_text(members["manifest"].decode("utf-8"))
    if plan.get("version") != version:
        raise ValueError("Projected library version differs")
    report = dict(scope="roku_projected_library_source_match", source_revision=revision,
                  version=version, library_members=len(observed), package_generated=False,
                  authorization="NOT_CONFERRED", runtime="NOT_RUN")
    return report, members


def verify_projected_library(revision, plan):
    """Devuelve evidencia de correspondencia sin exponer los bytes proyectados."""
    report, _ = _verified_projected_library(revision, plan)
    return report


def compile_projected_library(revision, plan, node, toolchain):
    """Compila sólo la proyección verificada en un directorio temporal privado."""
    if not node.is_absolute() or not node.is_file():
        raise ValueError("Pass the absolute path to the pinned Node executable")
    report, members = _verified_projected_library(revision, plan)
    compiler = ROOT / "build/roku/compile_sources.mjs"
    with TemporaryDirectory(prefix="xpr-verified-library-compile-") as directory:
        source = Path(directory)
        for name, data in members.items():
            path = source / name
            path.parent.mkdir(parents=True, exist_ok=True)
            with path.open("xb") as output:
                output.write(data)
        process = subprocess.run(
            [str(node), str(compiler), "--toolchain", str(toolchain.resolve()), "--source", directory],
            cwd=ROOT, stdout=subprocess.PIPE, check=True, timeout=240,
            env=source_node_environment(),
        )
    receipt = json.loads(process.stdout)
    if (receipt.get("scope") != "bright_script_source_compile" or receipt.get("compile") != "PASS"
            or receipt.get("physical") != "NOT_RUN"
            or any(receipt.get(flag) is not False for flag in ("package_generated", "staging_written", "deploy"))):
        raise ValueError("Projected library compile receipt exceeds source-only scope")
    return {**report, "scope": "roku_projected_library_source_compile", "projected_compile": receipt}


def simulate_assembly(revision, node, toolchain, *, bootstrap_identity=False):
    """Usa el flujo local y sólo un marcador sintético interno, no un artefacto externo."""
    preflight = prove_embedded_sources(revision, node, toolchain, bootstrap_identity=bootstrap_identity)
    _, entries = runtime_entries(revision)
    members = {}
    for path, mode, kind in entries:
        if path.startswith(APP_ROOT + "/"):
            if (mode, kind) != (b"100644", b"blob"):
                raise ValueError("Expected regular app source members")
            members[path.removeprefix(APP_ROOT + "/")] = blob(revision, path)
    if members.keys() != HOST_MEMBERS:
        raise ValueError("Expected the exact embedded host members before planning")
    library_sources = project_library_sources(revision, entries)
    version = roku_version_text(members["manifest"].decode("utf-8"))
    if roku_version_text(library_sources["manifest"].decode("utf-8")) != version:
        raise ValueError("Application and library manifest versions differ")
    entry = subprocess.run(
        [str(node), "--input-type=module", "-e", ENTRY_TRANSFORM,
         "identity" if bootstrap_identity else "legacy"], cwd=ROOT,
        input=members[MAIN], stdout=subprocess.PIPE, env=source_node_environment(),
        check=True, timeout=20,
    ).stdout
    digest = sha(FIXTURE_PAYLOAD)
    receipt = dict(role=LIBRARY_ROLE, revision=revision, version=version, sha256=digest)
    assembly = assemble_source_members(
        members, entry, FIXTURE_PAYLOAD, receipt, preflight["host_compile"],
        revision=revision, version=version, expected_sha256=digest,
        bootstrap_identity=bootstrap_identity,
    )
    return dict(
        scope="roku_embedded_source_assembly_simulation", source_revision=revision,
        version=version, entry_scene="BootstrapScene", local_library_uri=LIBRARY_URI,
        library_payload="SYNTHETIC_ONLY_NOT_ZIP", library_archive_present=False,
        package_generated=False, runtime="NOT_RUN", authorization="NOT_CONFERRED",
        source_preflight=preflight, member_sha256={name: sha(data) for name, data in assembly.items()},
        planned_source_inventories={
            "xupertv-app": inventory_bytes({**members, MAIN: entry}),
            "xupertv-lib": inventory_bytes(library_sources),
        },
        planned_library_provider_files={
            MANIFEST_PATH: sha(library_sources["manifest"]),
            ROOT_PATH: sha(library_sources[NESTED_ROOT]),
        },
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--revision", required=True)
    parser.add_argument("--node", required=True, type=Path)
    parser.add_argument("--toolchain", required=True, type=Path)
    parser.add_argument("--bootstrap-entry-identity", action="store_true")
    args = parser.parse_args()
    try:
        report = simulate_assembly(args.revision, args.node, args.toolchain,
                                   bootstrap_identity=args.bootstrap_entry_identity)
    except (ValueError, OSError, subprocess.SubprocessError) as error:
        parser.error(str(error))
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()

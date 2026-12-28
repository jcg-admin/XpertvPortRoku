"""Modela el ensamble de fuentes para el perfil embebido, con datos sintéticos."""

import argparse
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from bind_source_proof import source_node_environment
from embedded_library import LIBRARY_ROLE, LIBRARY_URI, plan_embedded_library
from embedded_source_preflight import prove_embedded_sources
from prepare_sources import APP_ROOT, LIB_ROOT, ROOT, blob, roku_version, runtime_entries, sha


MAIN = "source/Main.brs"
FIXTURE_PAYLOAD = b"XPR opaque embedded library simulation; not a ZIP."
ENTRY_TRANSFORM = (
    'import { readFileSync } from "node:fs";'
    'import { bootstrapEntry } from "./build/roku/compile_sources.mjs";'
    'process.stdout.write(bootstrapEntry(readFileSync(0)));'
)


def assemble_source_members(members, compiled_entry, payload, receipt, host,
                            *, revision, version, expected_sha256):
    """Aplica el traspaso a un mapa en memoria, sin escribir ni autenticar ZIP."""
    tracked_main = members.get(MAIN)
    if (not isinstance(tracked_main, bytes) or "manifest" not in members
            or host.get("source_revision") != revision or host.get("project") != "xupertv-app"
            or host.get("entry_scene") != "BootstrapScene" or host.get("compile") != "PASS"
            or host.get("runtime") != "NOT_RUN" or host.get("package_generated") is not False
            or host.get("library_archive_present") is not False
            or host.get("tracked_main_sha256") != sha(tracked_main)
            or not isinstance(compiled_entry, bytes)
            or host.get("compiled_main_sha256") != sha(compiled_entry)
            or compiled_entry == tracked_main):
        raise ValueError("Embedded assembly does not match the verified bootstrap entry")
    library = plan_embedded_library(
        payload, receipt, expected_revision=revision, expected_version=version,
        expected_sha256=expected_sha256, app_members=members,
    )
    return dict(sorted({**members, MAIN: compiled_entry, library.member: library.payload}.items()))


def simulate_assembly(revision, node, toolchain):
    """Usa el flujo local y sólo un marcador sintético interno, no un artefacto externo."""
    preflight = prove_embedded_sources(revision, node, toolchain)
    _, entries = runtime_entries(revision)
    members = {}
    for path, mode, kind in entries:
        if path.startswith(APP_ROOT + "/"):
            if (mode, kind) != (b"100644", b"blob"):
                raise ValueError("Expected regular app source members")
            members[path.removeprefix(APP_ROOT + "/")] = blob(revision, path)
    with TemporaryDirectory(prefix="xpr-embedded-version-") as directory:
        manifest = Path(directory) / "manifest"
        manifest.write_bytes(members["manifest"])
        version = roku_version(manifest.parent)
        manifest.write_bytes(blob(revision, LIB_ROOT + "/manifest"))
        if roku_version(manifest.parent) != version:
            raise ValueError("Application and library manifest versions differ")
    entry = subprocess.run(
        [str(node), "--input-type=module", "-e", ENTRY_TRANSFORM], cwd=ROOT,
        input=members[MAIN], stdout=subprocess.PIPE, env=source_node_environment(),
        check=True, timeout=20,
    ).stdout
    digest = sha(FIXTURE_PAYLOAD)
    receipt = dict(role=LIBRARY_ROLE, revision=revision, version=version, sha256=digest)
    assembly = assemble_source_members(
        members, entry, FIXTURE_PAYLOAD, receipt, preflight["host_compile"],
        revision=revision, version=version, expected_sha256=digest,
    )
    return dict(
        scope="roku_embedded_source_assembly_simulation", source_revision=revision,
        version=version, entry_scene="BootstrapScene", local_library_uri=LIBRARY_URI,
        library_payload="SYNTHETIC_ONLY_NOT_ZIP", library_archive_present=False,
        package_generated=False, runtime="NOT_RUN", authorization="NOT_CONFERRED",
        source_preflight=preflight, member_sha256={name: sha(data) for name, data in assembly.items()},
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--revision", required=True)
    parser.add_argument("--node", required=True, type=Path)
    parser.add_argument("--toolchain", required=True, type=Path)
    args = parser.parse_args()
    try:
        report = simulate_assembly(args.revision, args.node, args.toolchain)
    except (ValueError, OSError, subprocess.SubprocessError) as error:
        parser.error(str(error))
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()

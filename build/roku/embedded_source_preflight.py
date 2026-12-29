"""Comprueba el carril local de fuentes de la biblioteca embebida, sin ZIP."""

import argparse
import json
from pathlib import Path
import re
import subprocess

from bind_source_proof import compile_local_receipt
from embedded_library import LIBRARY_ROLE, LIBRARY_URI
from library_provider import MANIFEST_PATH, PROVIDER, ROOT_NAME, ROOT_PATH, RSG_VERSION, prove_provider


def require_host_entry_mode(host, bootstrap_identity):
    """Rechaza recibos cruzados entre la entrada histórica y la canónica."""
    if not bootstrap_identity:
        if "entry_transform" in host:
            raise ValueError("Unexpected bootstrap identity marker in legacy mode")
        return
    digest = host.get("tracked_main_sha256")
    if (host.get("entry_transform") != "identity" or not isinstance(digest, str)
            or not re.fullmatch(r"[a-f0-9]{64}", digest)
            or host.get("compiled_main_sha256") != digest):
        raise ValueError("Bootstrap identity requires matching entry digests")


def bind_preflight(revision, provider, host, library, *, bootstrap_identity=False):
    """Vincula comprobantes internos; no admite ni autentica pruebas externas."""
    if (not re.fullmatch(r"[a-f0-9]{40}", revision)
            or any(report.get("source_revision") != revision for report in (provider, host, library))):
        raise ValueError("Embedded source proof revisions differ")
    if (provider.get("scope") != "roku_library_provider_source_proof"
            or provider.get("provider") != PROVIDER or provider.get("rsg_version") != RSG_VERSION
            or provider.get("qualified_root") != f"{PROVIDER}:{ROOT_NAME}"
            or provider.get("package_generated") is not False or provider.get("runtime") != "NOT_RUN"):
        raise ValueError("Unexpected library provider proof")
    if (host.get("scope") != "roku_bootstrap_host_source_compile" or host.get("project") != "xupertv-app"
            or host.get("entry_scene") != "BootstrapScene" or host.get("library_archive_present") is not False
            or library.get("scope") != "roku_library_project_source_compile"
            or library.get("project") != LIBRARY_ROLE):
        raise ValueError("Unexpected embedded host or library role and source selection")
    require_host_entry_mode(host, bootstrap_identity)
    for report in (host, library):
        if (report.get("compile") != "PASS" or report.get("physical") != "NOT_RUN"
                or report.get("runtime") != "NOT_RUN"
                or any(report.get(flag) is not False for flag in ("package_generated", "staging_written", "deploy"))):
            raise ValueError("Unexpected source compiler outcome")
    for key in ("node", "brighterscript", "lock_sha256", "compile_profile_sha256"):
        if not host.get(key) or host[key] != library.get(key):
            raise ValueError("Embedded source compiler identities differ")
    files = provider.get("files", {})
    for path, key in ((MANIFEST_PATH, "manifest_sha256"), (ROOT_PATH, "library_root_sha256")):
        digest = files.get(path)
        if not isinstance(digest, str) or not re.fullmatch(r"[a-f0-9]{64}", digest) or digest != library.get(key):
            raise ValueError("Provider proof and compiled library input hashes differ")
    return dict(
        scope="roku_embedded_source_preflight", source_revision=revision,
        embedded_slot=LIBRARY_URI, embedded_slot_state="ABSENT",
        provider_source=provider, host_compile=host, library_compile=library,
        package_generated=False, runtime="NOT_RUN", authorization="NOT_CONFERRED",
    )


def prove_embedded_sources(revision, node, toolchain, *, bootstrap_identity=False):
    """Ejecuta las dos validaciones y verifica las pruebas de fuentes internas."""
    provider = prove_provider(revision)
    host = compile_local_receipt(revision, node, toolchain, "--bootstrap-revision",
                                 bootstrap_identity=bootstrap_identity)
    library = compile_local_receipt(revision, node, toolchain, "--library-revision")
    return bind_preflight(revision, provider, host, library, bootstrap_identity=bootstrap_identity)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--revision", required=True)
    parser.add_argument("--node", required=True, type=Path)
    parser.add_argument("--toolchain", required=True, type=Path)
    parser.add_argument("--bootstrap-entry-identity", action="store_true")
    args = parser.parse_args()
    try:
        report = prove_embedded_sources(args.revision, args.node, args.toolchain,
                                        bootstrap_identity=args.bootstrap_entry_identity)
    except (ValueError, OSError, subprocess.SubprocessError) as error:
        parser.error(str(error))
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()

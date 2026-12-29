"""Prueba declaraciones de la biblioteca desde fuentes Git locales exactas."""

import argparse
import json
import re
import xml.etree.ElementTree as ET

from prepare_sources import LIB_ROOT, blob, require_local_commit, runtime_entries, sha


PROVIDER = "XuperTVLib"
RSG_VERSION = "1.3"
ROOT_NAME = "LibraryRoot"
MANIFEST_PATH = LIB_ROOT + "/manifest"
ROOT_PATH = LIB_ROOT + "/components/LibraryRoot.xml"


def inspect_provider(manifest: bytes, root_xml: bytes) -> dict[str, str]:
    """Exige una sola declaración canónica por campo, sin equivalencias."""
    expected = {"sg_component_libs_provided": PROVIDER, "rsg_version": RSG_VERSION}
    observed = {name: [] for name in expected}
    for line in manifest.decode("utf-8").splitlines():
        if line.lstrip().startswith("#"):
            continue
        key, _, _ = line.partition("=")
        normalized = key.strip().casefold()
        if normalized in observed:
            observed[normalized].append(line)
    if any(observed[key] != [f"{key}={value}"] for key, value in expected.items()):
        raise ValueError("Missing or conflicting library provider or RSG declaration")
    try:
        root = ET.fromstring(root_xml)
    except ET.ParseError as error:
        raise ValueError("Missing or malformed library root declaration") from error
    if root.tag != "component" or root.get("name") != ROOT_NAME or root.get("extends") != "Group":
        raise ValueError("Expected the exact LibraryRoot Group declaration")
    return dict(provider=PROVIDER, rsg_version=RSG_VERSION, qualified_root=f"{PROVIDER}:{ROOT_NAME}")


def prove_provider(revision: str) -> dict:
    """Vincula los dos blobs regulares al mismo commit; no carga la biblioteca."""
    if not re.fullmatch(r"[a-f0-9]{40}", revision):
        raise ValueError("An exact Git commit is required")
    require_local_commit(revision)
    _, entries = runtime_entries(revision)
    indexed = {path: (mode, kind) for path, mode, kind in entries}
    if any(indexed.get(path) != (b"100644", b"blob") for path in (MANIFEST_PATH, ROOT_PATH)):
        raise ValueError("Missing or non-regular library provider source input")
    manifest = blob(revision, MANIFEST_PATH)
    root_xml = blob(revision, ROOT_PATH)
    return {
        "scope": "roku_library_provider_source_proof",
        "source_revision": revision,
        **inspect_provider(manifest, root_xml),
        "files": {MANIFEST_PATH: sha(manifest), ROOT_PATH: sha(root_xml)},
        "package_generated": False,
        "runtime": "NOT_RUN",
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--revision", required=True)
    args = parser.parse_args()
    try:
        proof = prove_provider(args.revision)
    except ValueError as error:
        parser.error(str(error))
    print(json.dumps(proof, indent=2))


if __name__ == "__main__":
    main()

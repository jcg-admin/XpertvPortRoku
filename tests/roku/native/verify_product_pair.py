"""Verifica sin red las identidades y diferencias productivas 0004–0005."""
import argparse
from io import BytesIO
import json
from pathlib import Path
import re
from zipfile import ZipFile

from provenance import NativeError, ROOT, git, identify

ROLLBACK_VERSION = "2.0.54"
CANDIDATE_VERSION = "2.0.55"
ENTRY_COUNT = 69
SETTINGS = "components/SettingsScreen.xml"
EXPECTED_DELTA = frozenset({
    "components/17c82.brs", "components/5ac93.brs", SETTINGS,
    "components/Tasks/68d2f.brs", "components/Tasks/ManifestProxy.xml",
    "manifest",
})
ENGINEERING_MARKER = re.compile(rb"xpr_native_|xprlive|xprarm(?:live|cause)|xprattach(?:live|cause)|lab[ \t_-]+c06",
                                re.IGNORECASE)


def validate_payload(original, newer):
    """Rechaza cambios de población, identidad y marcas de ingeniería."""
    if (set(original) != set(newer) or len(newer) != ENTRY_COUNT
            or len({key.casefold() for key in newer}) != ENTRY_COUNT):
        raise NativeError("product_pair_inventory_mismatch")
    for path, data in newer.items():
        if not (path == "manifest" or path.startswith(("components/", "images/", "rsc/", "source/"))):
            raise NativeError("product_pair_non_runtime_member")
        if (path == "manifest" or path.endswith((".brs", ".xml"))) and ENGINEERING_MARKER.search(data):
            raise NativeError("product_pair_engineering_marker")
    changed = {name for name in original if original[name] != newer[name]}
    if changed != EXPECTED_DELTA:
        raise NativeError("product_pair_delta_mismatch")
    old_manifest = original["manifest"]
    old_subtitle = b"subtitle=Candidato Roku-only 0003 ("
    old_build = b"\nbuild_version=54\n"
    label = b'text="Candidato Roku-only 0003 '
    if (old_manifest.count(old_subtitle) != 1 or old_manifest.count(old_build) != 1
            or original[SETTINGS].count(label) != 1):
        raise NativeError("product_pair_identity_preimage_mismatch")
    expected_manifest = old_manifest.replace(old_subtitle, old_subtitle.replace(b"0003", b"0005"))
    expected_manifest = expected_manifest.replace(old_build, b"\nbuild_version=55\n")
    if (newer["manifest"] != expected_manifest
            or newer[SETTINGS] != original[SETTINGS].replace(label, label.replace(b"0003", b"0005"))):
        raise NativeError("product_pair_visible_identity_mismatch")
    return sorted(changed)


def verify_pair(original, candidate, repo=ROOT):
    """Valida ambos recibos antes de comparar los miembros ya autenticados."""
    if original.resolve() == candidate.resolve():
        raise NativeError("product_pair_requires_distinct_artifacts")
    original_id, original_bytes = identify(original, ROLLBACK_VERSION, repo)
    candidate_id, candidate_bytes = identify(candidate, CANDIDATE_VERSION, repo)
    git(repo, "merge-base", "--is-ancestor", original_id["revision"], candidate_id["revision"])
    with ZipFile(BytesIO(original_bytes)) as before, ZipFile(BytesIO(candidate_bytes)) as after:
        changed = validate_payload(
            {name: before.read(name) for name in before.namelist()},
            {name: after.read(name) for name in after.namelist()},
        )
    return {"rollback": original_id, "candidate": candidate_id, "changed_members": changed,
            "unchanged_members": original_id["entries"] - len(changed), "scope": "offline_packaging_only",
            "native_execution": "NOT_RUN"}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("original", type=Path)
    parser.add_argument("candidate", type=Path)
    parser.add_argument("--git-root", type=Path, default=ROOT)
    args = parser.parse_args()
    try:
        report = verify_pair(args.original, args.candidate, args.git_root)
    except NativeError as exc:
        parser.exit(2, f"{exc}\n")
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()

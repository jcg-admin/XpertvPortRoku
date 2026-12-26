"""Comprueba ZIP LAB C06 y su reversión 0004 sin conectar con Roku."""
import argparse
from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

from evaluate_live_profile import PLAYER, engineering_manifest, overlay
from provenance import NativeError, ROOT, git, identify

PRODUCT_VERSION = "2.0.54"
LAB_VERSION = "2.0.154"
LAB_PROOF = "tests/roku/native/live_profile/lab-c06-build-proof.json"
OBSERVER = "tests/roku/native/live_profile/observe_live.brs"
EXPECTED_DELTA = frozenset(("manifest", PLAYER))


def read_members(book):
    """Proyecta los bytes ya verificados por identify."""
    return {entry.filename: book.read(entry) for entry in book.infolist()}


def verify_delta(original, laboratory, probe):
    """Exige que el contenido sólo difiera por la instrumentación autorizada."""
    if original.keys() != laboratory.keys():
        raise NativeError("lab_pair_inventory_mismatch")
    changed = {name for name in original if original[name] != laboratory[name]}
    if changed != EXPECTED_DELTA:
        raise NativeError("lab_pair_delta_mismatch")
    try:
        expected_manifest = engineering_manifest(original["manifest"])
        expected_player = overlay(original[PLAYER], probe)
    except ValueError:
        raise NativeError("lab_pair_invalid_preimage") from None
    if laboratory["manifest"] != expected_manifest or laboratory[PLAYER] != expected_player:
        raise NativeError("lab_pair_overlay_mismatch")
    return sorted(changed)


def verify_lab_layout(book):
    """Verifica el formato reproducible del ZIP de laboratorio, no lo regenera."""
    infos = book.infolist()
    names = [info.filename for info in infos]
    if (names != sorted(names) or len(names) != len({name.casefold() for name in names})
            or book.comment):
        raise NativeError("lab_pair_archive_order_mismatch")
    for info in infos:
        if (info.date_time != (1980, 1, 1, 0, 0, 0) or info.create_system != 3
                or info.external_attr != 0o100644 << 16 or info.compress_type != ZIP_DEFLATED
                or info.extra or info.comment):
            raise NativeError("lab_pair_archive_metadata_mismatch")


def verify_pair(original, laboratory, repo=ROOT):
    """Valida ambos recibos, el vínculo al original y toda la sobreposición."""
    if original.resolve() == laboratory.resolve():
        raise NativeError("lab_pair_requires_distinct_artifacts")
    production_id, production_bytes = identify(original, PRODUCT_VERSION, repo)
    lab_id, lab_bytes = identify(laboratory, LAB_VERSION, repo)
    proof = json.loads(git(repo, "show", f"{lab_id['receipt_revision']}:{LAB_PROOF}"))
    if (proof.get("archive") != production_id or proof.get("engineering_only") is not True
            or proof.get("native_execution") != "NOT_RUN" or proof.get("installed") is not False):
        raise NativeError("lab_pair_receipt_binding_mismatch")
    probe = git(repo, "show", f"{lab_id['revision']}:{OBSERVER}")
    with ZipFile(BytesIO(production_bytes)) as prod, ZipFile(BytesIO(lab_bytes)) as lab:
        verify_lab_layout(lab)
        changes = verify_delta(read_members(prod), read_members(lab), probe)
    if proof.get("changed_temporary_members") != changes:
        raise NativeError("lab_pair_receipt_delta_mismatch")
    return {
        "product": production_id, "laboratory": lab_id, "changed_members": changes,
        "unchanged_members": production_id["entries"] - len(changes),
        "observer_sha256": sha256(probe).hexdigest(),
        "scope": "offline_packaging_only", "native_execution": "NOT_RUN",
    }


def main():
    """Comprueba un par existente, sin generar un tercer paquete."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("original", type=Path)
    parser.add_argument("laboratory", type=Path)
    parser.add_argument("--git-root", type=Path, default=ROOT)
    args = parser.parse_args()
    try:
        proof = verify_pair(args.original, args.laboratory, args.git_root)
    except NativeError as exc:
        parser.exit(2, f"{exc}\n")
    print(json.dumps(proof, indent=2))


if __name__ == "__main__":
    main()

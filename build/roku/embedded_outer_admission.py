"""Coteja la admisión exterior estricta; no escribe ni confiere autorización."""

import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess

from embedded_archive_guard import MAX_ARCHIVE_BYTES
from embedded_inner_provenance import regular_git_blob, verify_inner_provenance
from embedded_library_build import POLICY
from embedded_outer_readiness import check_outer_composition, read_regular
from embedded_phase_contract import MAX_CONTRACT_BYTES, read_embedded_contract, unique_members
from embedded_phase_inputs import MAX_OBSERVED_BYTES
from embedded_zip_canonical import verify_canonical_zip
from package_channel import require_roku_gate
from prepare_sources import ROOT, git, require_local_commit


RECIPE = "build/roku/embedded_outer_admission.py"
CANONICAL_VERIFIER = "build/roku/embedded_zip_canonical.py"


def digest(raw):
    return sha256(raw).hexdigest()


def checked_bytes(revision, name):
    """Coteja el blob Git regular sin interpretar el EOL de un checkout."""
    raw = regular_git_blob(revision, name)
    local = ROOT / name
    if local.resolve(strict=True) != local or local.read_bytes().replace(b"\r\n", b"\n") != raw:
        raise ValueError(f"Outer review input differs from its exact Git blob: {name}")
    return raw


def verify_outer_admission(revision, outer_contract, source_plan, outer_evidence,
                           library_path, receipt_path, inner_contract, inner_recipe, inner_evidence):
    """Verifica la modalidad de sólo lectura, sin aceptar un contrato writer."""
    report, _ = verify_outer_inputs(
        revision, outer_contract, source_plan, outer_evidence, library_path, receipt_path,
        inner_contract, inner_recipe, inner_evidence,
    )
    return report


def verify_outer_inputs(revision, outer_contract, source_plan, outer_evidence,
                        library_path, receipt_path, inner_contract, inner_recipe, inner_evidence,
                        *, writer_recipe=None):
    """Retorna bytes auditados retenidos en memoria; no abre la custodia."""

    if not isinstance(revision, str) or not re.fullmatch(r"[a-f0-9]{40}", revision):
        raise ValueError("Expected the exact outer product revision")
    require_local_commit(revision)
    head = git("rev-parse", "--verify", "HEAD").strip().decode("ascii")
    git("merge-base", "--is-ancestor", revision, head)
    if writer_recipe is None:
        recipe = checked_bytes(revision, RECIPE)
        checked_bytes(revision, CANONICAL_VERIFIER)
    else:
        # El contrato writer conserva la identidad del auditor del producto.
        # Su ejecución actual queda fijada además por el cierre de herramientas.
        recipe = regular_git_blob(revision, RECIPE)
    checked_bytes(head, POLICY)
    approved = read_embedded_contract(
        outer_contract, expected_phase="outer", revision=revision, require_inner_provenance=True,
        observed_source_plan=source_plan, observed_recipe=recipe, observed_writer_recipe=writer_recipe,
    )
    outer_digest = digest(outer_contract)
    read_regular(outer_evidence, MAX_OBSERVED_BYTES)
    require_roku_gate(outer_evidence, revision, outer_digest)

    receipt = read_regular(receipt_path, MAX_CONTRACT_BYTES)
    if digest(receipt) != approved["inner_receipt_sha256"]:
        raise ValueError("Inner receipt pin differs from the adjudicated bytes")
    library = read_regular(library_path, MAX_ARCHIVE_BYTES)
    if digest(library) != approved["library_sha256"]:
        raise ValueError("Inner library pin differs from the adjudicated bytes")
    history = verify_inner_provenance(
        revision, approved["inner_authority_commit"], inner_evidence,
        inner_contract, source_plan, inner_recipe, library, receipt,
    )
    verify_canonical_zip(library)
    composition, members = check_outer_composition(
        revision, approved, json.loads(source_plan, object_pairs_hook=unique_members),
        library, json.loads(receipt, object_pairs_hook=unique_members), contract_digest=outer_digest,
    )
    report = dict(scope="roku_embedded_outer_admission_review", **composition, inner_provenance=history,
                inner_receipt_sha256=approved["inner_receipt_sha256"], recipe_sha256=digest(recipe),
                inner_archive_canonical=True,
                source_plan_sha256=digest(source_plan), authorization="NOT_CONFERRED",
                package_generated=False, runtime="NOT_RUN")
    return report, members


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("revision")
    for arg in ("outer_contract", "source_plan", "outer_evidence", "inner_library", "inner_receipt",
                "inner_contract", "inner_recipe", "inner_evidence"):
        parser.add_argument(arg, type=Path)
    args = parser.parse_args()
    try:
        report = verify_outer_admission(
            args.revision, read_regular(args.outer_contract, MAX_CONTRACT_BYTES),
            read_regular(args.source_plan, MAX_OBSERVED_BYTES), args.outer_evidence,
            args.inner_library, args.inner_receipt, read_regular(args.inner_contract, MAX_CONTRACT_BYTES),
            read_regular(args.inner_recipe, MAX_OBSERVED_BYTES), args.inner_evidence,
        )
    except (OSError, ValueError, TypeError, RecursionError, subprocess.SubprocessError) as error:
        parser.error(str(error))
    print(json.dumps(report, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()

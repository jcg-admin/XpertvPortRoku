"""Construye el anfitrión privado sólo con admisión exterior exacta."""

import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory

from embedded_archive_guard import MAX_ARCHIVE_BYTES, inspect_embedded_archives
from embedded_library import LIBRARY_MEMBER, LIBRARY_ROLE
from embedded_library_build import RECIPE_FILES as INNER_TOOL_FILES
from embedded_library_build import custody_path, digest, json_bytes, require_supervised_lab
from embedded_outer_admission import verify_outer_inputs
from embedded_outer_readiness import read_regular
from embedded_phase_contract import MAX_CONTRACT_BYTES, unique_members
from embedded_phase_inputs import MAX_OBSERVED_BYTES
from embedded_zip_canonical import verify_canonical_zip
from embedded_zip_simulation import _serialize_members
from prepare_sources import ROOT, git
from recipe_identity import git_recipe_files


RECIPE_FILES = (*INNER_TOOL_FILES, "build/ci/embedded_host_build.sh",
                *(f"build/roku/{name}.py" for name in (
                    "embedded_host_build", "embedded_inner_provenance", "embedded_outer_admission",
                    "embedded_outer_readiness", "embedded_zip_canonical", "recipe_identity",
                )))


def writer_identity(head):
    """Fija herramientas y no incluye política mutable ni revisión de producto."""
    return json_bytes(dict(
        scope="roku_embedded_outer_writer_recipe", archive_method="canonical_zip_stored",
        python=sys.implementation.name, python_version=list(sys.version_info),
        files=git_recipe_files(head, RECIPE_FILES, checkout=ROOT),
    ))


def build_host(revision, contract, source_plan, outer_evidence, library_path, receipt_path,
               inner_contract, inner_recipe, inner_evidence, output):
    """Escribe sólo el archivo interior ya auditado y comprueba el resultado final."""
    if os.environ.get("XPR_EXECUTION_LANE") != "private":
        raise ValueError("Select the supervised private execution lane explicitly")
    head = git("rev-parse", "--verify", "HEAD").strip().decode("ascii")
    if git("status", "--porcelain=v1", "--untracked-files=all").strip():
        raise ValueError("Expected a clean recipe checkout")
    recipe = writer_identity(head)
    review, members = verify_outer_inputs(
        revision, contract, source_plan, outer_evidence, library_path, receipt_path,
        inner_contract, inner_recipe, inner_evidence, writer_recipe=recipe,
    )
    require_supervised_lab(outer_evidence, revision)
    version = review["version"]
    name = f"XuperTV-Roku-{version}.zip"
    output = custody_path(output, expected_name=name)
    plan = json.loads(source_plan, object_pairs_hook=unique_members)
    payload = _serialize_members(members)
    with TemporaryDirectory(dir=output.parent, prefix=".embedded-host-") as directory:
        temporary = Path(directory) / name
        with temporary.open("xb") as stream:
            stream.write(payload)
        observed = read_regular(temporary, MAX_ARCHIVE_BYTES)
        verify_canonical_zip(observed)
        proof = inspect_embedded_archives(
            observed, dict(role=LIBRARY_ROLE, revision=revision, version=version, sha256=digest(members[LIBRARY_MEMBER])),
            expected_revision=revision, expected_version=version, expected_sha256=review["library_sha256"],
            expected_provider_files=plan["planned_library_provider_files"],
            expected_app_inventory=review["app_inventory"],
            expected_library_inventory=plan["planned_source_inventories"]["xupertv-lib"],
        )
        custody_path(output, expected_name=name)
        os.link(temporary, output)
    return dict(
        scope="roku_private_outer_host_build", revision=revision, recipe_revision=head, version=version,
        sha256=proof["outer_sha256"], bytes=len(observed), members=proof["outer_members"],
        library_members=proof["nested_members"], library_sha256=proof["nested_library_sha256"],
        library_receipt_sha256=review["inner_receipt_sha256"], inner_provenance=review["inner_provenance"],
        contract_sha256=review["contract_sha256"], source_plan_sha256=review["source_plan_sha256"],
        recipe_sha256=digest(recipe), review_recipe_sha256=review["recipe_sha256"],
        archive_verified=True, authorization="ADJUDICATED_OUTER_ONLY", runtime="NOT_RUN", published=False,
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("recipe")
    build = commands.add_parser("build")
    build.add_argument("revision")
    for arg in ("contract", "source_plan", "outer_evidence", "library", "receipt", "inner_contract",
                "inner_recipe", "inner_evidence", "output"):
        build.add_argument(arg, type=Path)
    args = parser.parse_args()
    try:
        if args.command == "recipe":
            head = git("rev-parse", "--verify", "HEAD").strip().decode("ascii")
            raw = writer_identity(head)
        else:
            raw = json_bytes(build_host(
                args.revision, read_regular(args.contract, MAX_CONTRACT_BYTES),
                read_regular(args.source_plan, MAX_OBSERVED_BYTES), args.outer_evidence, args.library, args.receipt,
                read_regular(args.inner_contract, MAX_CONTRACT_BYTES),
                read_regular(args.inner_recipe, MAX_OBSERVED_BYTES), args.inner_evidence, args.output,
            ))
    except (OSError, ValueError, RuntimeError, TypeError, RecursionError, subprocess.SubprocessError) as error:
        parser.error(str(error))
    sys.stdout.buffer.write(raw)


if __name__ == "__main__":
    main()

"""Contrasta biblioteca y recibo con la admisión interna histórica de Git."""

import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess

from embedded_archive_guard import MAX_ARCHIVE_BYTES, inspect_inner_library
from embedded_library_build import POLICY, RECIPE_FILES
from embedded_outer_readiness import inner_handoff, read_regular
from embedded_phase_contract import MAX_CONTRACT_BYTES, read_embedded_contract, unique_members
from embedded_phase_inputs import MAX_OBSERVED_BYTES
from embedded_source_assembly import verify_projected_library
from prepare_sources import blob, git, require_local_commit
from verify_qualification_gate import evaluate


def digest(raw):
    return sha256(raw).hexdigest()


def read_object(raw):
    value = json.loads(raw.decode("utf-8"), object_pairs_hook=unique_members)
    if not isinstance(value, dict):
        raise ValueError("Expected a JSON object")
    return value


def regular_git_blob(revision, path):
    """No admite symlinks Git ni descarga objetos."""
    entry = git("ls-tree", "-z", revision, "--", path)
    metadata, separator, name = entry.partition(b"\t")
    if not separator or name != path.encode() + b"\0" or not re.fullmatch(rb"100644 blob [a-f0-9]{40}", metadata):
        raise ValueError(f"Expected a regular historic Git input: {path}")
    return blob(revision, path)


def check_recipe(approval, raw):
    recipe = read_object(raw)
    python = recipe.get("python_version")
    if (recipe.keys() != {"scope", "archive_method", "python", "python_version", "files"}
            or recipe["scope"] != "roku_embedded_inner_recipe"
            or recipe["archive_method"] != "canonical_zip_stored"
            or not isinstance(recipe["python"], str) or not re.fullmatch(r"[a-z][a-z0-9_]*", recipe["python"])
            or not isinstance(python, list) or len(python) != 5
            or any(type(number) is not int or number < 0 for number in (*python[:3], python[4]))
            or python[3] not in ("alpha", "beta", "candidate", "final")):
        raise ValueError("Invalid historical inner recipe envelope")
    expected = {name: digest(regular_git_blob(approval, name)) for name in RECIPE_FILES}
    if recipe["files"] != expected:
        raise ValueError("Historical inner recipe code identities differ")


def check_historical_gate(revision, approval, evidence_path, contract_digest):
    """Reaplica los predicados vigentes sobre el documento de política histórico."""
    raw = regular_git_blob(approval, POLICY)
    policy = read_object(raw)
    evidence = read_object(read_regular(evidence_path, MAX_OBSERVED_BYTES))
    for action, pin in (("packaging", contract_digest), ("supervised_lab", None)):
        reasons = evaluate(policy, evidence, evidence_path.parent, action, package_authorization_sha256=pin)
        if evidence.get("revision") != revision:
            reasons.append("requested_revision_mismatch")
        if reasons:
            raise ValueError(f"Historical Quality Gate denied {action}: {', '.join(reasons)}")
    return digest(raw)


def verify_inner_provenance(revision, approval, evidence, contract, source_plan, recipe, library, receipt):
    """Exige una revisión de admisión elegida fuera del recibo; no la autoriza."""
    if any(not isinstance(oid, str) or not re.fullmatch(r"[a-f0-9]{40}", oid) or oid == "0" * 40
           for oid in (revision, approval)):
        raise ValueError("Expected exact product and trusted historic admission commits")
    for commit in (revision, approval):
        require_local_commit(commit)
    git("merge-base", "--is-ancestor", revision, approval)
    git("merge-base", "--is-ancestor", approval, "HEAD")
    approved = read_embedded_contract(
        contract, expected_phase="inner", revision=revision,
        observed_source_plan=source_plan, observed_recipe=recipe,
    )
    policy_digest = check_historical_gate(revision, approval, evidence, digest(contract))
    check_recipe(approval, recipe)
    plan = read_object(source_plan)
    verify_projected_library(revision, plan)

    receipt = read_object(receipt)
    if receipt.get("recipe_revision") != approval:
        raise ValueError("Private inner build recipe revision differs from the selected admission")
    library_digest = digest(library)
    inner_handoff(receipt, {**approved, "library_sha256": library_digest},
                  outer_digest=None, library_size=len(library))
    if (receipt["contract_sha256"] != digest(contract)
            or receipt["recipe_sha256"] != digest(recipe)):
        raise ValueError("Private inner build receipt differs from adjudicated recipe or contract")
    proof = inspect_inner_library(
        library, expected_version=approved["version"],
        expected_provider_files=plan["planned_library_provider_files"],
        expected_library_inventory=plan["planned_source_inventories"]["xupertv-lib"],
    )
    if proof["members"] != receipt["members"]:
        raise ValueError("Private inner build receipt member count differs")

    return dict(scope="roku_embedded_inner_historical_provenance", source_revision=revision,
                admission_revision=approval, historical_policy_sha256=policy_digest,
                inner_contract_sha256=digest(contract), inner_recipe_sha256=digest(recipe),
                source_plan_sha256=digest(source_plan), library_sha256=library_digest,
                library_members=proof["members"], historical_controls_matched=True,
                authorization="NOT_CONFERRED", package_generated=False, runtime="NOT_RUN")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("revision")
    parser.add_argument("approval", help="Exact historical admission commit chosen outside the receipt")
    for arg in ("evidence", "contract", "source_plan", "recipe", "library", "receipt"):
        parser.add_argument(arg, type=Path)
    args = parser.parse_args()
    try:
        report = verify_inner_provenance(
            args.revision, args.approval, args.evidence,
            read_regular(args.contract, MAX_CONTRACT_BYTES), read_regular(args.source_plan, MAX_OBSERVED_BYTES),
            read_regular(args.recipe, MAX_OBSERVED_BYTES), read_regular(args.library, MAX_ARCHIVE_BYTES),
            read_regular(args.receipt, MAX_CONTRACT_BYTES),
        )
    except (OSError, ValueError, TypeError, RecursionError, subprocess.SubprocessError) as error:
        parser.error(str(error))
    print(json.dumps(report, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()

"""Verifica el anfitrión con una biblioteca existente, sin producir un ZIP exterior."""

import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess

from embedded_archive_guard import HOST_MEMBERS, MAX_ARCHIVE_BYTES, inspect_inner_library
from embedded_library import LIBRARY_ROLE, LIBRARY_URI, plan_embedded_library
from embedded_phase_contract import MAX_CONTRACT_BYTES, unique_members, verify_embedded_phase
from embedded_phase_inputs import MAX_OBSERVED_BYTES, valid_pin
from embedded_source_assembly import inventory_bytes
from prepare_sources import APP_ROOT, COMPOSED_ROOTS, blob, git, require_local_commit, runtime_entries
from build_candidate import roku_version_text


RECIPE = "build/roku/embedded_outer_readiness.py"
BOOTSTRAP = "components/BootstrapScene/BootstrapScene.brs"
URI_ASSIGNMENT = re.compile(rb"(?im)^[ \t]*m\.libraryLoader\.uri[ \t]*=[ \t]*([^\r\n]*)")


def tracked_recipe(revision):
    """Coteja la receta de verificación fija; no atestigua al lanzador."""
    entry = git("ls-tree", "-z", revision, "--", RECIPE)
    metadata, separator, path = entry.partition(b"\t")
    if (not separator or path != RECIPE.encode("ascii") + b"\0"
            or not re.fullmatch(rb"100644 blob [a-f0-9]{40}", metadata)):
        raise ValueError("Expected the regular outer verification recipe at the exact revision")
    observed = blob(revision, RECIPE)
    if observed != Path(__file__).read_bytes().replace(b"\r\n", b"\n"):
        raise ValueError("Outer verification recipe differs from the checkout")
    return observed


def project_host_members(revision):
    """Obtiene sólo el anfitrión canónico, sin sustituir fuentes de arranque."""
    roots, entries = runtime_entries(revision)
    if roots != COMPOSED_ROOTS:
        raise ValueError("Expected both embedded source projects")
    members = {}
    for path, mode, kind in entries:
        if not path.startswith(APP_ROOT + "/"):
            continue
        name = path.removeprefix(APP_ROOT + "/")
        if name not in HOST_MEMBERS or name in members or (mode, kind) != (b"100644", b"blob"):
            raise ValueError("Unexpected or ambiguous embedded host member")
        members[name] = blob(revision, path)
    if members.keys() != HOST_MEMBERS:
        raise ValueError("Missing embedded host members")
    return members


def read_regular(path, max_bytes):
    if path.is_symlink() or not path.is_file():
        raise ValueError("Expected a regular local evidence file")
    with path.open("rb") as stream:
        raw = stream.read(max_bytes + 1)
    if not 0 < len(raw) <= max_bytes:
        raise ValueError("Invalid local evidence file size")
    return raw


def inner_handoff(receipt, approved, *, outer_digest, library_size):
    """Coteja el recibo interno sin usarlo como autorización exterior."""
    fields = {
        "scope", "role", "revision", "recipe_revision", "version", "sha256", "bytes",
        "members", "recipe_sha256", "contract_sha256", "source_plan_sha256",
        "archive_verified", "authorization", "runtime", "host_package_generated", "published",
    }
    if not isinstance(receipt, dict) or receipt.keys() != fields:
        raise ValueError("Expected the complete private inner build receipt")
    producer = receipt["recipe_revision"]
    if (receipt["scope"] != "roku_private_inner_library_build" or receipt["role"] != LIBRARY_ROLE
            or receipt["revision"] != approved["revision"] or receipt["version"] != approved["version"]
            or receipt["sha256"] != approved["library_sha256"]
            or receipt["source_plan_sha256"] != approved["source_plan_sha256"]
            or receipt["contract_sha256"] == outer_digest
            or not all(valid_pin(receipt[key]) for key in ("contract_sha256", "recipe_sha256"))
            or not isinstance(producer, str) or not re.fullmatch(r"[a-f0-9]{40}", producer)
            or producer == "0" * 40 or type(receipt["bytes"]) is not int
            or receipt["bytes"] != library_size or type(receipt["members"]) is not int
            or receipt["members"] < 1 or receipt["archive_verified"] is not True
            or receipt["authorization"] != "ADJUDICATED_INNER_ONLY" or receipt["runtime"] != "NOT_RUN"
            or receipt["host_package_generated"] is not False or receipt["published"] is not False):
        raise ValueError("Private inner build receipt differs from the pinned outer inputs")
    return {key: receipt[key] for key in ("role", "revision", "version", "sha256")}


def verify_outer_readiness(revision, contract, source_plan, gate_evidence, library_path, receipt_path):
    """Verifica admisión y composición sin generar, reempacar o publicar artefactos."""
    if not isinstance(revision, str) or not re.fullmatch(r"[a-f0-9]{40}", revision):
        raise ValueError("Expected the exact outer product revision")
    require_local_commit(revision)
    recipe = tracked_recipe(revision)
    verify_embedded_phase(contract, expected_phase="outer", revision=revision,
                          gate_evidence=gate_evidence, observed_source_plan=source_plan,
                          observed_recipe=recipe)
    approved = json.loads(contract.decode("utf-8"), object_pairs_hook=unique_members)
    plan = json.loads(source_plan.decode("utf-8"), object_pairs_hook=unique_members)
    library = read_regular(library_path, MAX_ARCHIVE_BYTES)
    receipt = json.loads(read_regular(receipt_path, MAX_CONTRACT_BYTES).decode("utf-8"),
                         object_pairs_hook=unique_members)
    contract_digest = sha256(contract).hexdigest()
    result, _ = check_outer_composition(revision, approved, plan, library, receipt, contract_digest=contract_digest)
    return dict(scope="roku_embedded_outer_readiness", **result,
                source_plan_sha256=sha256(source_plan).hexdigest(),
                recipe_sha256=sha256(recipe).hexdigest(), authorization="NOT_CONFERRED",
                package_generated=False, runtime="NOT_RUN")


def check_outer_composition(revision, approved, plan, library, receipt, *, contract_digest):
    """Coteja bytes observados una sola vez por invocación, sin otorgar admisión."""
    inventories = plan["planned_source_inventories"]
    host = project_host_members(revision)
    if inventory_bytes(host) != inventories["xupertv-app"]:
        raise ValueError("Projected host source inventory differs")
    if roku_version_text(host["manifest"].decode("utf-8")) != approved["version"]:
        raise ValueError("Projected host version differs")
    assignments = [value.strip() for value in URI_ASSIGNMENT.findall(host[BOOTSTRAP])]
    if assignments != [b'"' + LIBRARY_URI.encode("ascii") + b'"']:
        raise ValueError("Expected the single canonical local library URI in the host")

    identity = inner_handoff(receipt, approved, outer_digest=contract_digest, library_size=len(library))
    slot = plan_embedded_library(
        library, identity, expected_revision=revision, expected_version=approved["version"],
        expected_sha256=approved["library_sha256"], app_members=host,
    )
    inspected = inspect_inner_library(
        slot.payload, expected_version=approved["version"],
        expected_provider_files=plan["planned_library_provider_files"],
        expected_library_inventory=inventories["xupertv-lib"],
    )
    if inspected["members"] != receipt["members"]:
        raise ValueError("Private inner build receipt member count differs")
    members = {**host, slot.member: slot.payload}
    report = dict(source_revision=revision, version=approved["version"],
                  local_library_uri=slot.uri, library_sha256=inspected["library_sha256"],
                  app_inventory=inventory_bytes(members), contract_sha256=contract_digest)
    return report, members


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("revision")
    for arg in ("contract", "source_plan", "gate_evidence", "library", "receipt"):
        parser.add_argument(arg, type=Path)
    args = parser.parse_args()
    try:
        report = verify_outer_readiness(
            args.revision, read_regular(args.contract, MAX_CONTRACT_BYTES),
            read_regular(args.source_plan, MAX_OBSERVED_BYTES), args.gate_evidence,
            args.library, args.receipt,
        )
    except (OSError, ValueError, TypeError, RecursionError, subprocess.CalledProcessError) as error:
        parser.error(str(error))
    print(json.dumps(report, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()

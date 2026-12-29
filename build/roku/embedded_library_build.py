"""Construye sólo la biblioteca interna en custodia privada adjudicada."""

import argparse
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory

from embedded_archive_guard import inspect_inner_library
from embedded_library import LIBRARY_ROLE
from embedded_phase_contract import MAX_CONTRACT_BYTES, verify_embedded_phase
from embedded_phase_inputs import MAX_OBSERVED_BYTES
from embedded_source_assembly import _verified_projected_library
from embedded_zip_simulation import _serialize_members
from prepare_sources import ROOT, blob, git, require_local_commit


POLICY = "build/roku-only/qualification_gate.json"
RECIPE_FILES = (
    ".agents/tools/packages.py", ".agents/tools/roku_channel_root.py",
    "build/ci/embedded_library_build.sh", "build/ci/python_path.sh",
    "build/declarative/package_channel.py", "build/roku-only/build_candidate.py",
    *(f"build/roku/{name}.py" for name in (
        "bind_source_proof", "embedded_archive_guard", "embedded_library", "embedded_library_build",
        "embedded_phase_contract", "embedded_phase_inputs", "embedded_source_assembly",
        "embedded_source_preflight", "embedded_zip_simulation", "library_provider",
        "prepare_sources", "verify_qualification_gate",
    )),
)


def digest(raw):
    return sha256(raw).hexdigest()


def json_bytes(record):
    return (json.dumps(record, sort_keys=True, indent=2) + "\n").encode("utf-8")


def exact_recipe(head):
    """Conserva la identidad Git del código, no sus finales de línea en disco."""
    files = {}
    for name in (*RECIPE_FILES, POLICY):
        path = ROOT / name
        raw = blob(head, name)
        if path.resolve(strict=True) != path or path.read_bytes().replace(b"\r\n", b"\n") != raw:
            raise ValueError("Recipe or Gate policy differs from committed Git bytes: " + name)
        if name != POLICY:
            files[name] = digest(raw)
    # La política se valida pero no se incluye en el hash que ella misma adjudica.
    return json_bytes(dict(scope="roku_embedded_inner_recipe", archive_method="canonical_zip_stored",
                           python=sys.implementation.name, python_version=list(sys.version_info),
                           files=files))


def read_document(path, maximum):
    """Lee un documento regular bajo el límite de su contrato."""
    if not path.is_file():
        raise ValueError("Expected a regular input document")
    with path.open("rb") as source:
        raw = source.read(maximum + 1)
    if not 0 < len(raw) <= maximum:
        raise ValueError("Missing or oversized input document")
    return raw


def custody_path(output, *, expected_name="xupertv-lib.zip"):
    """Impide reutilizar un destino o apuntar al árbol de trabajo."""
    if os.name != "posix":
        raise ValueError("Verified POSIX custody is required until native ACL checks are available")
    if (not output.is_absolute() or output.name != expected_name
            or ".." in output.parts
            or not output.parent.is_dir() or output.parent.resolve(strict=True) != output.parent
            or output.parent.is_relative_to(ROOT) or output.exists() or output.is_symlink()):
        raise ValueError(f"Require a new {expected_name} in direct private custody outside the checkout")
    directory = output.parent.stat()
    if directory.st_uid != os.geteuid() or directory.st_mode & 0o077:
        raise ValueError("Use a private custody directory accessible only to its owner")
    return output


def require_supervised_lab(evidence, revision):
    """Reusa la adjudicación supervisada sin suplir la fase de empaquetado."""
    gate = subprocess.run(
        [sys.executable, "-B", "-E", "-s", str(ROOT / "build/roku/verify_qualification_gate.py"),
         str(evidence), "--revision", revision, "--action", "supervised_lab"],
        capture_output=True, text=True, check=False, timeout=30,
    )
    if gate.returncode:
        raise ValueError("Quality Gate denied supervised custody: " + gate.stdout.strip())


def build_inner(revision, evidence, contract, source_plan, output):
    """Autoriza primero, coteja las fuentes exactas y escribe sólo tras releer."""
    if os.environ.get("XPR_EXECUTION_LANE") != "private":
        raise ValueError("Select the supervised private execution lane explicitly")
    if not re.fullmatch(r"[a-f0-9]{40}", revision):
        raise ValueError("Expected a full Git commit")
    output = custody_path(output)
    require_local_commit(revision)
    head = git("rev-parse", "--verify", "HEAD").strip().decode("ascii")
    git("merge-base", "--is-ancestor", revision, head)
    if git("status", "--porcelain=v1", "--untracked-files=all").strip():
        raise ValueError("Expected a clean recipe checkout")
    recipe = exact_recipe(head)
    raw = read_document(contract, MAX_CONTRACT_BYTES)
    plan_bytes = read_document(source_plan, MAX_OBSERVED_BYTES)
    read_document(evidence, MAX_OBSERVED_BYTES)
    verify_embedded_phase(raw, expected_phase="inner", revision=revision, gate_evidence=evidence,
                          observed_source_plan=plan_bytes, observed_recipe=recipe)

    require_supervised_lab(evidence, revision)

    plan = json.loads(plan_bytes)
    report, members = _verified_projected_library(revision, plan)
    payload = _serialize_members(members)
    # Se vuelve a leer el archivo temporal antes de exponerlo por enlace exclusivo.
    with TemporaryDirectory(dir=output.parent, prefix=".inner-library-") as directory:
        staged = Path(directory) / output.name
        with staged.open("xb") as archive:
            archive.write(payload)
        proof = inspect_inner_library(
            staged.read_bytes(), expected_version=report["version"],
            expected_provider_files=plan["planned_library_provider_files"],
            expected_library_inventory=plan["planned_source_inventories"]["xupertv-lib"],
        )
        custody_path(output)
        os.link(staged, output)
    return dict(scope="roku_private_inner_library_build", role=LIBRARY_ROLE, revision=revision,
                recipe_revision=head, version=report["version"], sha256=proof["library_sha256"],
                bytes=proof["library_bytes"], members=proof["members"],
                recipe_sha256=digest(recipe), contract_sha256=digest(raw),
                source_plan_sha256=digest(plan_bytes), archive_verified=True,
                authorization="ADJUDICATED_INNER_ONLY", runtime="NOT_RUN",
                host_package_generated=False, published=False)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("recipe")
    build = commands.add_parser("build")
    build.add_argument("revision")
    for argument in ("evidence", "contract", "source_plan", "output"):
        build.add_argument(argument, type=Path)
    args = parser.parse_args()
    try:
        if args.command == "recipe":
            head = git("rev-parse", "--verify", "HEAD").strip().decode("ascii")
            raw = exact_recipe(head)
        else:
            raw = json_bytes(build_inner(args.revision, args.evidence, args.contract, args.source_plan, args.output))
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError) as error:
        parser.error(str(error))
    sys.stdout.buffer.write(raw)


if __name__ == "__main__":
    main()

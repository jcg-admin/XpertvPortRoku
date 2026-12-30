"""Evalúa el Quality Gate, sin empaquetar ni ejecutar pruebas físicas."""
import argparse
from dataclasses import dataclass
from hashlib import file_digest, sha256
import json
import os
from pathlib import Path
import re
import sys
import subprocess

POLICY = Path(__file__).resolve().parents[1] / "roku-only" / "qualification_gate.json"
HEX = re.compile(r"[a-f0-9]{64}")
OID = re.compile(r"[a-f0-9]{40}")
ACTIONS = ("packaging", "supervised_lab", "physical_request")
REQUIRED = {
    "functional_red_green": "productive_behavior_regression",
    "functional_loopback": "real_media_integration",
    "source_delta": "reproducible_offline_integration",
}


def evaluate(policy, evidence, root, action, *, package_authorization_sha256=None):
    """Sólo una decisión registrada en la política admite evidencia concreta."""
    blockers = []
    if (policy.get("schema") != "xpr_roku_qualification_gate_v1"
            or policy.get("exit") != REQUIRED or action not in ACTIONS):
        return ["invalid_policy"]
    if evidence.get("baseline") != policy.get("baseline"):
        blockers.append("baseline_mismatch")
    revision = evidence.get("revision")
    if not isinstance(revision, str) or OID.fullmatch(revision) is None:
        blockers.append("revision_not_pinned")
    approved = policy.get("admission")
    if not isinstance(approved, dict):
        blockers.append("direction_admission_absent")
        approved = {}
    if package_authorization_sha256 is not None and (
        action != "packaging"
        or not HEX.fullmatch(package_authorization_sha256)
        or approved.get("package_authorization_sha256") != package_authorization_sha256
    ):
        blockers.append("package_authorization_not_adjudicated")
    if approved.get("revision") != revision or not approved.get("direction_reference"):
        blockers.append("revision_not_adjudicated")
    authorized = approved.get("authorized_actions")
    if not isinstance(authorized, list) or action not in authorized:
        blockers.append("action_not_authorized")
    if not isinstance(approved.get("functional_scope"), str) or not approved["functional_scope"].strip():
        blockers.append("functional_scope_not_adjudicated")
    approved_evidence = approved.get("evidence")
    if not isinstance(approved_evidence, dict):
        approved_evidence = {}
    records = evidence.get("evidence")
    if not isinstance(records, dict):
        records = {}
    seen = set()
    for criterion, kind in REQUIRED.items():
        row = records.get(criterion)
        if (not isinstance(row, dict) or row.get("kind") != kind or row.get("status") != "PASS"
                or row.get("revision") != revision):
            blockers.append("missing_or_unqualified_" + criterion)
            continue
        digest = row.get("sha256")
        locator = row.get("path")
        if (not isinstance(digest, str) or HEX.fullmatch(digest) is None
                or digest != approved_evidence.get(criterion) or digest in seen
                or not isinstance(locator, str) or not locator):
            blockers.append("unapproved_evidence_" + criterion)
            continue
        seen.add(digest)
        try:
            relative = Path(locator)
            file = (root / relative).resolve()
            if (relative.is_absolute() or not file.is_relative_to(root.resolve())
                    or not file.is_file() or file.stat().st_size > 8 * 1024 * 1024
                    or sha256(file.read_bytes()).hexdigest() != digest):
                raise ValueError
        except (OSError, ValueError, RuntimeError):
            blockers.append("evidence_not_verified_" + criterion)
    return blockers


PRIVATE_ACTIONS = ("packaging", "supervised_lab")


REVIEWED_RECIPE_FILES = (
    "build/roku/verify_qualification_gate.py", "build/roku/lab0010_qualification.py",
    "build/roku/lab0010_source_delta.py", "build/roku-only/qualification_gate.json",
    "build/roku/embedded_phase_contract.py", "build/roku/embedded_inner_provenance.py",
    "build/roku/laboratory_profiles.py", "build/roku/lab0011-profile.json",
    "build/roku/lab0011_qualification.py",
    "build/roku/lab0012-profile.json", "build/roku/lab0012_qualification.py",
    "build/roku/lab0013-profile.json", "build/roku/lab0013-cases.json",
    "build/roku/lab0013_qualification.py",
)


def require_reviewed_tooling(git, reviewed_revision, phase):
    """Vincula la ejecución a la revisión confiable elegida fuera del informe."""
    if (not isinstance(reviewed_revision, str) or not OID.fullmatch(reviewed_revision)
            or reviewed_revision == "0" * 40 or phase not in ("inner", "outer")):
        raise ValueError("Expected exact reviewed tooling revision and phase")
    policy_path = "build/roku-only/qualification_gate.json"
    try:
        current = git("rev-parse", "HEAD").decode("ascii").strip()
        if git("rev-parse", "--verify", reviewed_revision + "^{commit}").decode().strip() != reviewed_revision:
            raise ValueError("Reviewed tooling must identify a commit directly")
        baseline = json.loads(git("cat-file", "blob", f"{reviewed_revision}:{policy_path}"))
        if not isinstance(baseline, dict) or "admission" not in baseline or baseline["admission"] is not None:
            raise ValueError("Reviewed tooling must hold an unadmitted policy")
        if phase == "inner":
            if current != reviewed_revision:
                raise ValueError("Inner producer must use the exact reviewed tooling")
        else:
            parents = git("rev-list", "--parents", "-n", "1", current).decode().split()
            changes = git("diff-tree", "--no-commit-id", "--name-only", "-r",
                          "-z", reviewed_revision, current).split(b"\0")
            if parents != [current, reviewed_revision] or changes != [policy_path.encode(), b""]:
                raise ValueError("Outer authority must be a single policy-only child of reviewed tooling")
            policy = json.loads(git("cat-file", "blob", f"{current}:{policy_path}"))
            if (not isinstance(policy, dict) or not isinstance(policy.get("admission"), dict)
                    or {k: v for k, v in policy.items() if k != "admission"}
                    != {k: v for k, v in baseline.items() if k != "admission"}):
                raise ValueError("Outer authority changes policy outside the admission slot")
    except subprocess.SubprocessError as error:
        raise ValueError("Reviewed tooling commit is unavailable") from error
    return current


def installed_private_producer(revision, reviewed_revision, phase):
    """Exige un checkout de autoridad limpio y los bytes exactos del ejecutor."""
    root = POLICY.resolve().parents[2]
    if not Path(__file__).with_name("lab0010_source_delta.py").is_file():
        raise ValueError("Trusted qualification producer is not configured")
    if not isinstance(revision, str) or not OID.fullmatch(revision) or revision == "0" * 40:
        raise ValueError("Expected an exact qualification commit")
    env = {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
    env.update(GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1",
               GIT_NO_LAZY_FETCH="1", GIT_TERMINAL_PROMPT="0")
    def git(*args):
        return subprocess.run(
            ["git", "--no-replace-objects", "-c", "protocol.allow=never", *args],
            cwd=root, env=env, check=True, capture_output=True, timeout=20,
            stdin=subprocess.DEVNULL,
        ).stdout
    current = require_reviewed_tooling(git, reviewed_revision, phase)
    git("merge-base", "--is-ancestor", revision, reviewed_revision)
    if git("status", "--porcelain=v1", "--untracked-files=all"):
        raise ValueError("Expected a clean qualification authority checkout")
    hashes = {}
    for name in REVIEWED_RECIPE_FILES:
        path = root / name
        if path.resolve(strict=True) != path or path.read_bytes() != git("cat-file", "blob", f"HEAD:{name}"):
            raise ValueError("Qualification recipe differs from committed bytes: " + name)
        hashes[name] = sha256(path.read_bytes()).hexdigest()
    from laboratory_profiles import select_laboratory
    profile = select_laboratory(revision)
    git("merge-base", "--is-ancestor", profile.red_revision, revision)
    from lab0010_qualification import evidence_run

    return evidence_run, {"revision": current, "reviewed_revision": reviewed_revision, "files": hashes}


def require_private_root(root):
    """Conserva evidencia en custodia directa, fuera de los fuentes."""
    checkout = POLICY.resolve().parents[2]
    if (os.name != "posix" or not root.is_absolute() or root.resolve(strict=True) != root
            or not root.is_dir() or root.is_relative_to(checkout)):
        raise ValueError("Expected direct POSIX custody outside the checkout")
    info = root.stat()
    if info.st_uid != os.geteuid() or info.st_mode & 0o077:
        raise ValueError("Expected owner-only qualification custody")


def require_baseline(policy, baseline_package):
    """Coteja el ZIP original en vez de confiar en una etiqueta del informe."""
    baseline = policy.get("baseline")
    if (not isinstance(baseline, dict) or not isinstance(baseline.get("sha256"), str)
            or not HEX.fullmatch(baseline["sha256"])
            or not baseline_package.is_absolute()
            or baseline_package.resolve(strict=True) != baseline_package
            or not baseline_package.is_file()):
        raise ValueError("Expected exact baseline package bytes")
    with baseline_package.open("rb") as stream:
        if file_digest(stream, "sha256").hexdigest() != baseline["sha256"]:
            raise ValueError("Baseline package SHA-256 differs")


@dataclass(frozen=True)
class HistoricalInnerInputs:
    """Archivos observados para demostrar la fase interna ya construida."""

    evidence: Path
    contract: bytes
    recipe: bytes
    library: bytes
    receipt: bytes


def require_historical_inner(policy, revision, approved, source_plan, inner):
    """Reaplica la admisión interna exacta sin modificar su commit de autoridad."""
    from embedded_inner_provenance import verify_inner_provenance

    prior = policy.get("admission")
    if (not isinstance(prior, dict) or prior.get("revision") != revision
            or prior.get("package_authorization_sha256") != sha256(inner.contract).hexdigest()
            or sha256(inner.library).hexdigest() != approved["library_sha256"]
            or sha256(inner.receipt).hexdigest() != approved["inner_receipt_sha256"]):
        raise ValueError("Historical inner authority or output pins differ")
    return verify_inner_provenance(
        revision, approved["inner_authority_commit"], inner.evidence, inner.contract,
        source_plan, inner.recipe, inner.library, inner.receipt,
    )


def generate_private_admission(policy, revision, phase, contract, source_plan, recipe, root,
                               *, baseline_package, produce_evidence=None, writer_recipe=None,
                               historical_inner=None):
    """Compone el candidato para un único contrato a partir de ejecución confiable.

    El ejecutor registrado recibe (revisión, fase, custodia), corre sus
    controles y retorna (evidencia, alcance funcional); el CLI no acepta
    proveedores, comandos, huellas de evidencia ni declaraciones PASS.
    La salida no se instala, no modifica la política y no construye.
    """
    if not callable(produce_evidence):
        raise ValueError("Trusted qualification producer is not configured")
    if policy.get("schema") != "xpr_roku_qualification_gate_v1" or policy.get("exit") != REQUIRED:
        raise ValueError("Expected the current Quality Gate policy")
    if (phase not in ("inner", "outer") or (phase == "outer") != (writer_recipe is not None)
            or (phase == "outer") != isinstance(historical_inner, HistoricalInnerInputs)):
        raise ValueError("Expected exact private build phase inputs and recipe")
    if phase == "inner" and policy.get("admission") is not None:
        raise ValueError("Expected the unadmitted inner Quality Gate policy")
    require_private_root(root)
    require_baseline(policy, baseline_package)

    # El verificador del contrato y los escritores conservan sus controles.
    from embedded_phase_contract import read_embedded_contract

    approved = read_embedded_contract(
        contract, expected_phase=phase, revision=revision,
        observed_source_plan=source_plan, observed_recipe=recipe,
        require_inner_provenance=(phase == "outer"),
        observed_writer_recipe=writer_recipe,
    )
    provenance = (require_historical_inner(policy, revision, approved, source_plan, historical_inner)
                  if phase == "outer" else None)
    evidence, scope = produce_evidence(revision, phase, root)
    if (not isinstance(evidence, dict) or evidence.get("revision") != revision
            or not isinstance(scope, str) or not scope.strip()):
        raise ValueError("Trusted qualification result does not match the revision or scope")
    records = evidence.get("evidence")
    if not isinstance(records, dict) or records.keys() != REQUIRED.keys():
        raise ValueError("Expected all three qualification records")
    for row in records.values():
        if not isinstance(row, dict) or not isinstance(row.get("path"), str):
            raise ValueError("Invalid qualification evidence path")
        locator = Path(row["path"])
        artifact = root / locator
        if (locator.is_absolute() or ".." in locator.parts
                or artifact.resolve(strict=True) != artifact or not artifact.is_file()):
            raise ValueError("Expected direct qualification evidence under custody")

    contract_sha = sha256(contract).hexdigest()
    candidate = dict(policy, admission=dict(
        revision=revision, direction_reference="standing-private-build-policy",
        authorized_actions=list(PRIVATE_ACTIONS), functional_scope=scope.strip(),
        evidence={key: records[key].get("sha256") for key in REQUIRED},
        package_authorization_sha256=contract_sha,
    ))
    for action in PRIVATE_ACTIONS:
        checks = {"package_authorization_sha256": contract_sha} if action == "packaging" else {}
        reasons = evaluate(candidate, evidence, root, action, **checks)
        if reasons:
            raise ValueError(", ".join(reasons))
    observed_plan = json.loads((root / records["source_delta"]["path"]).read_bytes())
    if (not isinstance(observed_plan, dict)
            or observed_plan.get("plan_sha256") != approved["source_plan_sha256"]
            or observed_plan.get("package_generated") is not False
            or observed_plan.get("runtime") != "NOT_RUN"):
        raise ValueError("Offline evidence differs from the approved source plan")
    return dict(policy_candidate=candidate, evidence=evidence, phase=phase,
                inner_provenance=provenance, applied=False, installed=False, published=False)


def read_generation_input(path, limit):
    if not path.is_absolute() or path.resolve(strict=True) != path or not path.is_file():
        raise ValueError("Expected a direct local generation input")
    with path.open("rb") as stream:
        raw = stream.read(limit + 1)
    if not 0 < len(raw) <= limit:
        raise ValueError("Invalid generation input size")
    return raw


def generation_main(argv):
    parser = argparse.ArgumentParser(description="Generate a private one-phase admission candidate")
    parser.add_argument("--revision", required=True)
    parser.add_argument("--phase", choices=("inner", "outer"), required=True)
    parser.add_argument("--tools-revision", required=True, help="Externally selected reviewed tooling commit")
    for name in ("baseline-package", "contract", "source-plan", "recipe", "custody"):
        parser.add_argument(f"--{name}", required=True, type=Path)
    parser.add_argument("--writer-recipe", type=Path)
    for name in ("inner-evidence", "inner-contract", "inner-recipe", "inner-library", "inner-receipt"):
        parser.add_argument(f"--{name}", type=Path)
    args = parser.parse_args(argv)
    if os.environ.get("XPR_EXECUTION_LANE") != "private":
        parser.error("Expected the private execution lane")
    try:
        producer, authority = installed_private_producer(args.revision, args.tools_revision, args.phase)
        policy = json.loads(POLICY.read_bytes())
        paths = (args.inner_evidence, args.inner_contract, args.inner_recipe,
                 args.inner_library, args.inner_receipt)
        if (args.phase == "outer" and not all(paths)) or (args.phase == "inner" and any(paths)):
            raise ValueError("Exact historical inner inputs are only required for the outer phase")
        historical_inner = None
        if args.phase == "outer":
            from embedded_archive_guard import MAX_ARCHIVE_BYTES

            read_generation_input(args.inner_evidence, 4 * 1024 * 1024)
            historical_inner = HistoricalInnerInputs(
                args.inner_evidence, read_generation_input(args.inner_contract, 64 * 1024),
                read_generation_input(args.inner_recipe, 4 * 1024 * 1024),
                read_generation_input(args.inner_library, MAX_ARCHIVE_BYTES),
                read_generation_input(args.inner_receipt, 64 * 1024),
            )
        report = generate_private_admission(
            policy, args.revision, args.phase, read_generation_input(args.contract, 64 * 1024),
            read_generation_input(args.source_plan, 4 * 1024 * 1024),
            read_generation_input(args.recipe, 4 * 1024 * 1024), args.custody,
            baseline_package=args.baseline_package, produce_evidence=producer,
            historical_inner=historical_inner,
            writer_recipe=(read_generation_input(args.writer_recipe, 64 * 1024)
                           if args.writer_recipe is not None else None),
        )
    except (OSError, TypeError, ValueError, RecursionError, subprocess.SubprocessError) as error:
        parser.error(str(error))
    print(json.dumps({**report, "recipe_authority": authority}, indent=2, sort_keys=True))
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--action", choices=ACTIONS, required=True)
    parser.add_argument("--revision", help="Require evidence for this exact Git commit")
    parser.add_argument("--package-authorization-sha256",
                        help="Require this exact package contract to be adjudicated")
    args = parser.parse_args()
    if args.revision is not None and not OID.fullmatch(args.revision):
        parser.error("Expected a full Git commit")
    try:
        policy = json.loads(POLICY.read_bytes())
        data = json.loads(args.evidence.read_bytes())
        if not isinstance(policy, dict) or not isinstance(data, dict):
            raise ValueError
        reasons = evaluate(policy, data, args.evidence.parent, args.action,
                           package_authorization_sha256=args.package_authorization_sha256)
        if args.revision is not None and data.get("revision") != args.revision:
            reasons.append("requested_revision_mismatch")
    except (OSError, ValueError, RecursionError):
        reasons = ["invalid_quality_gate_input"]
    print(json.dumps({"admitted": not reasons, "action": args.action, "blockers": reasons,
                      "physical_acceptance": "not_adjudicated"}, indent=2))
    return 2 if reasons else 0


if __name__ == "__main__":
    if sys.argv[1:2] == ["generate-private-admission"]:
        raise SystemExit(generation_main(sys.argv[2:]))
    raise SystemExit(main())

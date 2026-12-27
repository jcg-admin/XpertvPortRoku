"""Evalúa el Quality Gate, sin empaquetar ni ejecutar pruebas físicas."""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import re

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
    raise SystemExit(main())

"""Publica actividades concretas y separa comprobación de admisión de PBI."""

import project_management_reconciliation as audit

BACKLOG = "doc/project-management/planning/backlog/coordination-backlog.json"
CONTROL = "doc/project-management/planning/backlog/coordination-work-selection.json"


def apply(root, sheets, summary):
    """Ata cada actividad y dependencia al identificador oficial, sin autorizarlo."""
    items = audit.index_unique(audit.read(root, BACKLOG)["items"])
    control = audit.read(root, CONTROL)
    work = audit.index_unique(control["items"], "pbi")
    backlog = sheets["Product Backlog"]
    if set(items) != set(work) or control["owner"] != "XPR-COORD-01":
        raise ValueError("Incomplete coordination work population")
    for key, row in work.items():
        if (row["dependencies"] != items[key]["dependencies"] or row["authority"] != BACKLOG
                or row["mode"] != "independent_evidence_only"
                or not row["activity"] or not row["boundary"]):
            raise ValueError(f"Coordination authority differs: {key}")
        if row["disposition"] in {"partial_evidence_verified", "criterion_completed_verified"}:
            if not row["evidence"] or not (root / row["evidence"]).is_file():
                raise ValueError(f"Coordination evidence unavailable: {key}")
        elif row["disposition"] != "defined_not_closed":
            raise ValueError(f"Coordination activity cannot grant closure: {key}")
        if row["disposition"] == "criterion_completed_verified":
            receipt = audit.read(root, row["evidence"])
            if receipt["pbi"] != key or not receipt["criterion_result"].startswith("completed_verified_for_"):
                raise ValueError(f"Coordinator criterion not actually completed: {key}")
        if key == "XPR-PLN-PBI-0012" and row.get("procedure"):
            path = root / row["procedure"]
            result = audit.read(root, row["procedure"])
            controls = result["criteria_verified"]
            prepare = controls["XPR-TSK-ASIS-Q02-07"]
            if (result["admission_claimed"] or result["bld07_changed"]
                    or result["product_acceptance_claimed"]
                    or result["physical_execution"] != "NOT_RUN"
                    or result["reserved_historical_operations_executed"] != 0
                    or prepare["profiles"] != ["optimized", "diagnostic"]
                    or prepare["build_without_approval"] != "rejected_before_build"
                    or controls["XPR-TSK-ASIS-Q01-07"]["cases_passed"] != 27
                    or any(audit.digest(path.with_name(log).read_bytes()) != digest
                           for log, digest in result["sha256"].items())):
                raise ValueError("Profile preparation boundary differs")
    backlog["headers"].extend(["Next bounded activity", "Prerequisites", "Activity disposition",
                               "Verified artifact", "Procedure", "Activity boundary"])
    for row in backlog["rows"]:
        item = work.get(row[0])
        row.extend([
            item["activity"], " | ".join(item["dependencies"]) or None, item["disposition"],
            item["evidence"], item["procedure"], item["boundary"],
        ] if item else [None] * 6)
    summary["coordination_activity_selection"] = {
        "activities": len(work), "criteria_with_partial_evidence":
        sum(row["disposition"] == "partial_evidence_verified" for row in work.values()),
        "criteria_completed_in_scope":
        sum(row["disposition"] == "criterion_completed_verified" for row in work.values()),
        "new_product_authorizations": 0,
    }

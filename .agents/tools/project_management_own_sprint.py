"""Proyecta la meta de entrega propia sin sustituir Product Backlog."""

from collections import Counter
from pathlib import PurePosixPath
import re

import project_management_reconciliation as audit
from project_management_source_paths import current_path


SOURCE = "doc/project-management/planning/backlog/own-distribution-sprint.json"
LAB_SOURCE = "doc/project-management/planning/quality/roku-lab-builds.json"
ORDER = ("integration", "roku", "architecture", "desktop", "automation", "references",
         "quality-gate", "build", "qualification", "replacement")
STATES = {"queued", "in_progress", "verified_local", "blocked", "not_run"}


def apply_roku_lab(root, edges, summary):
    """Proyecta los preflights sin convertirlos en cualificación."""
    register = audit.read(root, LAB_SOURCE)
    if register["schema"] != "xpr_roku_lab_builds_v1":
        raise ValueError("Unknown Roku laboratory register")
    rows = []
    for lab_id, entry in audit.index_unique(register["builds"], "id").items():
        revision = entry["revision"]
        draft = entry["contract_draft"]
        if (not re.fullmatch(r"XPR-ROKU-LAB-[0-9]{4}", lab_id)
                or not re.fullmatch(r"[0-9a-f]{40}", revision)
                or entry["state"] != "blocked_preflight"
                or entry["artifact"] is not None
                or entry["construction"] != {"status": "NOT_RUN",
                                             "admission": "NOT_ADJUDICATED",
                                             "authorization_sha256": None}
                or entry["installation"] != {"status": "NOT_RUN",
                                             "admission": "NOT_ADJUDICATED"}
                or draft != {"revision": revision, "profile": "owned-roku",
                             "version": entry["version"],
                             "mode": "first_construction", "inputs": None}):
            raise ValueError(f"Invalid blocked laboratory record: {lab_id}")
        audit.git(root, "merge-base", "--is-ancestor", revision, "HEAD")
        gate = audit.read(root, entry["gate_result"])
        if gate["admitted"] is not False or not gate["blockers"]:
            raise ValueError(f"Missing laboratory gate refusal: {lab_id}")
        for focus in ("SPRINT-OWN-QUALITY-GATE", "SPRINT-OWN-BUILD",
                      "SPRINT-OWN-QUALIFICATION"):
            edges.append([lab_id, "PREPARES", focus, entry["state"], LAB_SOURCE])
        row = {"id": lab_id, "revision": revision, "state": entry["state"],
               "version": entry["version"], "artifact_sha256": None,
               "physical": entry["installation"]["status"]}
        alternative = entry.get("alternative_for_review", {})
        private = alternative.get("private_construction")
        if private is not None:
            if (alternative["not_selected"] is not False
                    or private["status"] != "BUILT_PRIVATE"
                    or private["physical"] != "NOT_RUN"
                    or private["distribution"] != "NOT_RUN"
                    or private["receipt_visibility"] != "PRIVATE_ONLY"
                    or type(private["verified_members"]) is not int
                    or private["verified_members"] <= 0):
                raise ValueError(f"Invalid private laboratory outcome: {lab_id}")
            audit.git(root, "merge-base", "--is-ancestor",
                      alternative["revision"], private["tools_revision"])
            audit.git(root, "merge-base", "--is-ancestor", private["tools_revision"], "HEAD")
            edges.append([lab_id, "RECORDS", "SPRINT-OWN-BUILD",
                          "private_lab_only_not_product_acceptance", LAB_SOURCE])
            row["private_construction"] = {"source_revision": alternative["revision"], **private}
        rows.append(row)
    summary["roku_lab_builds"] = rows


def apply(root, sheets, summary):
    if not (root / SOURCE).is_file():
        return
    plan = audit.read(root, SOURCE)
    if (plan["schema"] != "xpr_own_distribution_sprint_v1"
            or plan["authority"]["construction_and_final_disposition"] != "Dirección"
            or plan["authority"]["integration_and_evidence"] != "XPR-COORD-01"):
        raise ValueError("Sprint sin autoridad de construcción o integración")
    audit.git(root, "merge-base", "--is-ancestor", plan["authorized_input"], plan["scope_revision"])
    audit.git(root, "merge-base", "--is-ancestor", plan["scope_revision"], "HEAD")
    scope = plan.get("product_scope")
    if scope:
        if scope["active"] != ["roku", "bridge"]:
            raise ValueError("Unexpected active release scope")
        archive = audit.read(root, scope["evidence"])
        if archive["active_products"] != scope["active"] or archive["prod_built"] is not False:
            raise ValueError("Product scope and historical disposition differ")
    items = audit.index_unique(plan["items"], "id")
    if list(items) != list(ORDER):
        raise ValueError("Los diez frentes del sprint deben conservar el orden autorizado")
    pbis = {row[0]: row for row in sheets["Product Backlog"]["rows"]}
    edges = sheets["Traceability Matrix"]["rows"]
    references = {pbi: [] for pbi in pbis}
    result = []
    criterion_ids = set()
    value_links = summary.get("product_value_review", {}).get("sprint_tasks", {})
    for ordinal, key in enumerate(ORDER, 1):
        item = items[key]
        related = [item["pbi"], *item["related_pbi"]]
        deps = item["dependencies"]
        if (item["order"] != ordinal or item["owner"] != "XPR-COORD-01"
                or item["state"] not in STATES or item["priority"] not in {"P0", "P1"}
                or set(related) - pbis.keys()
                or not set(deps).issubset(ORDER[:ordinal - 1])
                or len(set(related)) != len(related) or len(set(deps)) != len(deps)
                or not all(item[field].strip() for field in ("front", "done", "residual"))
                or (key in {"build", "qualification", "replacement"}
                    and item["state"] not in {"blocked", "not_run"})):
            raise ValueError(f"Disposición de sprint inválida: {key}")
        for proof in item["evidence"]:
            if re.fullmatch(r"[0-9a-f]{40}", proof):
                audit.git(root, "merge-base", "--is-ancestor", proof, "HEAD")
            else:
                path = PurePosixPath(proof)
                candidate = current_path(root, proof)
                if (path.is_absolute() or ".." in path.parts
                        or not candidate.is_file() or not candidate.resolve().is_relative_to(root.resolve())):
                    raise ValueError(f"Evidencia de sprint inválida: {key}")
        criteria = item.get("criteria", [])
        for criterion in criteria:
            criterion_id = criterion["id"]
            if (not re.fullmatch(r"[A-Z][A-Z0-9-]+", criterion_id)
                    or criterion_id in criterion_ids
                    or criterion["state"] not in STATES | {"accepted"}
                    or not criterion["done"].strip()):
                raise ValueError(f"Criterio de sprint inválido: {criterion_id}")
            criterion_ids.add(criterion_id)
        if item["state"] == "verified_local" and any(
                criterion["state"] not in {"verified_local", "accepted"} for criterion in criteria):
            raise ValueError(f"Hay criterios pendientes en el frente: {key}")
        identity = "SPRINT-OWN-" + key.upper()
        for pbi in related:
            references[pbi].append(identity)
            edges.append([identity, "FOCUSES", pbi, "sprint_delivery_scope_not_pbi_acceptance", SOURCE])
        result.append([identity, ordinal, item["front"], item["owner"], ", ".join(related),
                       item["state"], ", ".join(deps), item["done"], item["residual"],
                       " | ".join(item["evidence"]), " | ".join(value_links.get(identity, [])),
                       item["priority"], " | ".join(
                           f"{c['id']} [{c['state']}] {c['done']}" for c in criteria)])
    sheets["Product Backlog"]["headers"].append("Own distribution sprint")
    for pbi, row in pbis.items():
        row.append(" | ".join(references[pbi]))
    sheets["Sprint Backlog"] = {
        "headers": ["Sprint criterion", "Order", "Workstream", "Owner", "PBI scope", "State",
                    "Dependencies", "Definition of Done", "Residual", "Evidence",
                    "Historical value tasks", "Priority", "Criteria"],
        "rows": result, "note": plan["sprint_goal"] + " No sustituye los PBI ni acepta el producto.",
    }
    if scope:
        if set(scope["historical_pbis"]) - pbis.keys():
            raise ValueError("Unknown historical Installer requirements")
        sheets["Product Backlog"]["headers"].append("Current product disposition")
        for pbi, row in pbis.items():
            row.append(scope["historical_pbis"].get(pbi))
        for pbi in scope["historical_pbis"]:
            edges.append(["SPRINT-OWN-BUILD", "EXCLUDES_HISTORICAL_SCOPE", pbi,
                          "historical_evidence_preserved_not_requalified", scope["evidence"]])
    if (root / LAB_SOURCE).is_file():
        apply_roku_lab(root, edges, summary)
    counts = Counter(item["state"] for item in items.values())
    summary["own_sprint"] = {"total": len(items), **{state: counts[state] for state in sorted(STATES)}}

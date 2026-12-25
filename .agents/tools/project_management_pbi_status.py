"""Proyecta estados y criterios de PBI sin deducir aceptación del número de tareas."""

from collections import Counter, defaultdict
from hashlib import sha256

import project_management_reconciliation as audit

BACKLOG = "doc/project-management/planning/backlog/"
PRODUCT = BACKLOG + "product-backlog.json"
COORDINATION = BACKLOG + "coordination-backlog.json"
PLAN = BACKLOG + "coordination-work-breakdown.json"
SELECTION = BACKLOG + "coordination-work-selection.json"


def apply(root, sheets, summary):
    """Reúne criterios íntegros, decisiones de alcance y trabajo siguiente."""
    sources = {p: audit.read(root, p)["items"] for p in (PRODUCT, COORDINATION)}
    known = {row["id"]: row for rows in sources.values() for row in rows}
    work = audit.read(root, PLAN)
    tasks = sheets["Task Board"]
    assert work["baseline_tasks_unmodified"] == len(tasks["rows"]) == 108
    projection = defaultdict(list)
    for row in tasks["rows"]:
        projection[row[2]].append(dict(zip(tasks["headers"], row, strict=True)))
    selection = audit.index_unique(audit.read(root, SELECTION)["items"], "pbi")
    if len(sources[PRODUCT]) != 19 or len(sources[COORDINATION]) != 13 or len(known) != 32:
        raise ValueError("Unexpected official PBI population")
    work_map = {(row["pbi"], row["deliverable_ordinal"]): row for row in work["items"]}
    expected = {(item["id"], index): deliverable for item in sources[COORDINATION]
                for index, deliverable in enumerate(item["refinement"]["deliverables"], 1)}
    if len(work_map) != len(work["items"]) or set(work_map) != set(expected):
        raise ValueError("Incomplete coordination decomposition")
    work_rows = []
    for (key, ordinal), row in work_map.items():
        item = known[key]
        if (row["deliverable"] != expected[key, ordinal] or row["authority"] != COORDINATION
                or row["owner"] != item["owner"] or row["trigger"] != item["refinement"]["trigger"]
                or row["readiness"] not in {"ready", "awaiting_source", "ongoing_control",
                                           "awaiting_environment", "awaiting_authorization"}
                or not row["entry_condition"].strip() or not row["next_action"].strip()
                or row["done_criterion"] != row["deliverable"]):
            raise ValueError(f"Invalid coordination deliverable: {key} / {ordinal}")
        work_rows.append([key, ordinal, row["deliverable"], row["owner"], row["readiness"],
                          row["next_action"], row["entry_condition"], row["done_criterion"],
                          " | ".join(item["dependencies"]), row["trigger"], row["authority"]])
    sheets["Coordination Work"] = {
        "headers": ["PBI", "Declared deliverable ordinal", "Deliverable", "Owner", "Readiness",
                    "Next action", "Entry condition", "Done criterion", "PBI prerequisites",
                    "Trigger", "Authority"],
        "rows": work_rows,
        "note": "Descomposición de coordinación, no altera las 108 tareas históricas ni emite despachos.",
    }
    summary_status = {}
    criteria = []
    for source, entries in sources.items():
        source_sha = sha256((root / source).read_bytes()).hexdigest()
        for index, item in enumerate(entries):
            key = item["id"]
            grouped = projection[key]
            status_counts = Counter(row["Current operational state"] for row in grouped)
            accepted_tasks = [row for row in grouped if row.get("Acceptance scope")]
            residual = "Adjudicar cada criterio PBI con evidencia directa; las aceptaciones de tarea no se heredan."
            selection_record = selection.get(key)
            evidence, effect = None, "not_adjudicated"
            reason = residual
            if selection_record:
                effect = "partial_evidence"
                evidence = selection_record["evidence"]
                reason = selection_record["boundary"]
                # El recibo de 0008 acredita exactamente recuperación independiente.
                # El 0012 sólo acredita laboratorios, no la cualificación integral.
                if key in {"XPR-PLN-PBI-0008", "XPR-PLN-PBI-0009"}:
                    receipt = audit.read(root, evidence)
                    if (selection_record["disposition"] != "criterion_completed_verified"
                            or receipt["pbi"] != key
                            or not receipt["criterion_result"].startswith("completed_verified_for_")):
                        raise ValueError("Independent custody criterion lacks authority")
                    effect = "met_bounded"
                    reason = "Control permanente por incremento; la aceptación del PBI no se infiere."
                    if key.endswith("0009"):
                        proof = (root / receipt["verification"]).read_bytes()
                        verified = audit.read(root, receipt["verification"])
                        if (sha256(proof).hexdigest() != receipt["verification_sha256"]
                                or verified["head"] != receipt["revision"]
                                or verified["candidate"]["operating_workbook_replaced"]
                                or verified["candidate"]["orphan_endpoints"] != 0
                                or verified["candidate"]["management_tests_passed"] != 58
                                or verified["candidate"]["verification"]["dashboard_formulas_verified"] != 95
                                or verified["dashboard_comparison"]["Tareas operativas"]["at_e8d242c"] != 108):
                            raise ValueError("Independent management view control differs")
                        reason = "Vistas del candidato cotejadas sin sustituir operativo ni crear Assignments."
                if key == "XPR-PLN-PBI-0012":
                    reason = "Comparación local acreditada; faltan ejecución nativa y obligaciones X02."
                state = "criterion_met_bounded" if effect == "met_bounded" else "partial_evidence_verified"
            elif status_counts["accepted"] or any(
                    name in status_counts for name in ("qualification", "lab_work_verified", "documentary_qualification")):
                state = "task_evidence_in_progress"
            elif status_counts["blocked"] or item["dependencies"]:
                state = "dependency_or_authority_open"
            elif grouped:
                state = "task_review_in_progress"
            else:
                state = "refinement_pending"
            for ordinal, statement in enumerate(item["acceptance"]):
                criteria.append([key, ordinal + 1, statement, effect, evidence, reason,
                                 f"{source}#/items/{index}/acceptance/{ordinal}", source_sha,
                                 " | ".join(item["source_ids"]), "met" if effect == "met_bounded" else "pending"])
            summary_status[key] = [state, len(accepted_tasks), len(grouped),
                                   len(item["acceptance"]), len(item["acceptance"]) * (effect == "met_bounded"),
                                   len(item["acceptance"]) * (effect != "met_bounded"), reason,
                                   " | ".join(item["dependencies"]),
                                   " | ".join(f"{name}={count}" for name, count in sorted(status_counts.items())),
                                   "not_granted"]
    sheets["PBI Criteria"] = {
        "headers": ["PBI", "Criterion ordinal", "Original criterion", "Disposition", "Evidence",
                    "Outstanding condition", "Authority locator", "Source SHA-256", "Source IDs", "Completion state"],
        "rows": criteria,
        "note": "Cumplimiento acotado no equivale a aceptación de PBI ni del producto.",
    }
    backlog = sheets["Product Backlog"]
    backlog["headers"].extend(["Operational PBI state", "Accepted task scopes", "Historical task denominator",
                              "PBI criteria total", "PBI criteria met bounded", "PBI criteria pending",
                              "PBI outstanding condition", "PBI prerequisites", "Current task state counts",
                              "PBI acceptance"])
    for row in backlog["rows"]:
        row.extend(summary_status.get(row[0], [None] * 10))
    counts = Counter(row[3] for row in criteria)
    summary["pbi_status"] = {
        "product": 19, "coordination": 13, "criteria": len(criteria),
        "criteria_met_bounded": counts["met_bounded"],
        "criteria_pending": len(criteria) - counts["met_bounded"],
        "coordination_work": len(work_rows),
        "accepted_pbi": 0,
    }

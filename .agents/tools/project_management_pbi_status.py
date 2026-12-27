"""Proyecta estados y criterios de PBI sin deducir aceptación del número de tareas."""

from collections import Counter, defaultdict
from hashlib import sha256
import json

import project_management_reconciliation as audit
import project_management_modular_backlog

BACKLOG = "doc/project-management/planning/backlog/"
PRODUCT = BACKLOG + "product-backlog.json"
COORDINATION = BACKLOG + "coordination-backlog.json"
PLAN = BACKLOG + "coordination-work-breakdown.json"
SELECTION = BACKLOG + "coordination-work-selection.json"
ADJUDICATION = "doc/project-management/planning/quality/pbi-criterion-adjudication.json"
RETAINED_CUSTODY = {"XPR-PLN-PBI-0008", "XPR-PLN-PBI-0009"}
PRIMARY_DOCUMENTARY = {"XPR-PBI-ASIS-" + name for name in ("D01", "D05", "C02", "C03", "C04", "C05", "Q03")}


def verify_criterion_authorities(root, control, sources):
    """Separa notas operativas del original fijado, sin cambiar sus criterios."""
    digests = control["source_sha256"]
    if set(digests) != set(sources):
        raise ValueError("PBI criterion authority population changed")
    for path in sources:
        original = audit.git(root, "show", f"{control['decision_cut']}:{path}")
        if sha256(original).hexdigest() != digests[path]:
            raise ValueError(f"Invalid original PBI authority digest: {path}")
        current = (root / path).read_bytes()
        if current == original:
            continue
        if path == PRODUCT:
            historical, active = json.loads(original), json.loads(current)
            old_notes = historical.pop("notes", None)
            new_notes = active.pop("notes", None)
            if (historical == active and isinstance(old_notes, list)
                    and isinstance(new_notes, list) and all(isinstance(n, str) for n in new_notes)):
                continue
        raise ValueError(f"PBI criterion authority bytes changed: {path}")


def individual_criteria(root, sources, known, projection):
    """Verifica población, texto original y evidencia de cada disposición."""
    control = audit.read(root, ADJUDICATION)
    if control["authority"] != "XPR-COORD-01":
        raise ValueError("PBI criterion review authority differs")
    audit.git(root, "merge-base", "--is-ancestor", control["decision_cut"], "HEAD")
    verify_criterion_authorities(root, control, sources)
    decisions = {}
    for record in control["criteria"]:
        pbi, ordinal = record["pbi"], record["ordinal"]
        key = (pbi, ordinal)
        if (pbi not in known or key in decisions or pbi in RETAINED_CUSTODY
                or not 1 <= ordinal <= len(known[pbi]["acceptance"])
                or record["criterion"] != known[pbi]["acceptance"][ordinal - 1]
                or record["scope"] != "documentary_deliverable"
                or record["status"] not in {"partial_evidence", "met_bounded"}
                or not record["observation"] or not record["residual"] or not record["evidence"]):
            raise ValueError(f"Invalid PBI criterion review: {key}")
        accepted = {row["Task ID"] for row in projection[pbi]
                    if row.get("Acceptance scope") == "documentary_deliverable"}
        tasks = set(record["documentary_tasks"])
        if not tasks <= accepted:
            raise ValueError(f"Unverified PBI task reference: {key}")
        if record["status"] == "met_bounded":
            supported = ordinal == 2 and pbi.startswith("XPR-PBI-ASIS-") and bool(tasks)
            supported |= ordinal == 1 and pbi in PRIMARY_DOCUMENTARY and (bool(tasks) or pbi.endswith(("C02", "C03")))
            if not supported:
                raise ValueError(f"Unsupported PBI criterion promotion: {key}")
        for obj in record["evidence"]:
            if obj.get("revision"):
                if obj["revision"] != control["decision_cut"]:
                    raise ValueError(f"Unapproved PBI evidence revision: {key}")
                raw = audit.git(root, "show", f"{obj['revision']}:{obj['path']}")
            else:
                raw = (root / obj["path"]).read_bytes()
            if sha256(raw).hexdigest() != obj["sha256"]:
                raise ValueError(f"PBI criterion evidence differs: {key}")
        decisions[key] = record
    expected = {(pbi, ordinal) for pbi, item in known.items() if pbi not in RETAINED_CUSTODY
                for ordinal in range(1, len(item["acceptance"]) + 1)}
    if decisions.keys() != expected:
        raise ValueError("Incomplete individual PBI criterion review")
    return decisions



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
    project_management_modular_backlog.apply(root, sheets, summary, known)
    reviewed = individual_criteria(root, sources, known, projection)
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
            per_pbi = []
            for ordinal, statement in enumerate(item["acceptance"], 1):
                record = reviewed.get((key, ordinal))
                if record:
                    criterion_effect = record["status"]
                    criterion_evidence = " | ".join(obj["path"] for obj in record["evidence"])
                    criterion_reason = f"{record['observation']} Límite: {record['residual']}"
                else:
                    criterion_effect, criterion_evidence, criterion_reason = effect, evidence, reason
                met = criterion_effect == "met_bounded"
                per_pbi.append(met)
                criteria.append([key, ordinal, statement, criterion_effect, criterion_evidence, criterion_reason,
                                 f"{source}#/items/{index}/acceptance/{ordinal - 1}", source_sha,
                                 " | ".join(item["source_ids"]), "met" if met else "pending"])
            if any(per_pbi):
                state = "criterion_met_bounded"
            elif reviewed.get((key, 1)):
                state = "partial_evidence_verified"
            if reviewed.get((key, 1)):
                reason = " | ".join(reviewed[key, ordinal]["residual"]
                                    for ordinal in range(1, len(per_pbi) + 1)
                                    if not per_pbi[ordinal - 1]) or "Alcance documental; no implica aceptación PBI."
            summary_status[key] = [state, len(accepted_tasks), len(grouped), len(per_pbi),
                                   sum(per_pbi), len(per_pbi) - sum(per_pbi), reason,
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

"""Proyecta terminación explícita, responsabilidad histórica y criterios resueltos."""

from collections import Counter
import json

import project_management_lifecycle as lifecycle
import project_management_reconciliation as audit
import project_management_scope as scope

ROOT = ".agents/workspace/agent-engineering/runs/coord-completion/"
BRIDGE = ROOT + "historical-bridge-task.json"
MEDIA = ROOT + "media-criteria.json"


def historical_bridge(root, sheets):
    """Verifica autoridad, revisión y resultado de 35 casos sin heredar cobertura."""
    control = audit.read(root, BRIDGE)
    raw = (root / control["results_source"]).read_bytes()
    if audit.digest(raw) != control["results_sha256"]:
        raise ValueError("Historical Bridge result file differs")
    source, line = control["authority"].rsplit(":", 1)
    context = (root / source).read_text(encoding="utf-8").splitlines()
    if "R02-08" not in context[int(line) - 1] or "BridgeTask" not in "\n".join(context[int(line) - 1:int(line) + 6]):
        raise ValueError("Historical Bridge task authority differs")
    group = json.loads(raw)["stages"]["green"]["suites"]["bridge_transport"]["cases"]
    rows = {r[0]: r for r in sheets["Test Cases"]["rows"]}
    boards = {r[0]: r for r in sheets["Task Board"]["rows"]}
    evidence = {r[0] for r in sheets["Evidence Register"]["rows"]}
    ids = audit.index_unique(control["cases"])
    if len(ids) != len(group) or len(ids) != 35:
        raise ValueError("Incomplete historical Bridge result population")
    revisions = {rows[key][7] for key in ids}
    if len(revisions) != 1:
        raise ValueError("Conflicting Bridge execution revisions")
    revision = revisions.pop()
    if audit.digest(audit.git(root, "show", f"{revision}:{control['test_source']}")) != control["test_sha256"]:
        raise ValueError("Historical Bridge oracle identity differs")
    edges = sheets["Traceability Matrix"]["rows"]
    for i, original in enumerate(group):
        case_id = f"ROKU:bridge_transport:{original['log_line']}"
        record = ids[case_id]
        row = rows[case_id]
        task, pbi = record["subject"], record["pbi"]
        if (case_id not in evidence or row[13] != "historical" or row[11] != "not_adjudicated"
                or row[2] != record["label"] or row[2] != original["case"]
                or row[3] != record["original_result"] or row[3] != original["status"]
                or record["execution_revision"] != revision or boards[task][2] != pbi
                or record["result_locator"] != f"{control['results_source']}#/stages/green/suites/bridge_transport/cases/{i}"):
            raise ValueError(f"Historical Bridge case differs: {case_id}")
        row[11], row[15:19] = "obligation_or_task_only", [pbi, task, "technical_responsibility", BRIDGE]
        for target in (task, pbi):
            edges.append([case_id, "APPLIES_TO", target, "historical_responsibility_only", control["authority"]])
    return len(ids)


def project_criteria(root, sheets, summary):
    """Vincula criterios cumplidos por alcance y conserva bloqueos de cierre."""
    media = audit.read(root, MEDIA)
    board = sheets["Task Board"]
    board_rows = {r[0]: r for r in board["rows"]}
    rtm = {r[0]: r for r in sheets["Operational RTM"]["rows"]}
    backlog = {r[0]: r for r in sheets["Product Backlog"]["rows"]}
    requirement_col = sheets["Product Backlog"]["headers"].index("Requirements addressed")
    edges = sheets["Traceability Matrix"]["rows"]
    product_root = ".agents/workspace/agent-engineering/runs/coord-post-milestone/product/"
    for entry in media["checks"]:
        task, requirement = entry["task"], entry.get("requirement")
        row = board_rows[task]
        path = product_root + entry["evidence"]
        source = entry["authority"]
        if (row[2] != entry["pbi"] or not (root / source).is_file()
                or audit.digest(audit.git(root, "show", f"{media['product_revision']}:{path}"))
                != entry["evidence_sha256"]):
            raise ValueError(f"Media criterion provenance differs: {task}")
        edges.append([path, "EXERCISES_SCOPE", task, "bounded_product_regression", source])
        sheets["Evidence Register"]["rows"].append([
            task, entry["criterion"], path, entry["evidence_sha256"], (root / path).stat().st_size,
            "XPR-COORD-01", media["product_revision"], "available", "bounded_product_regression",
            "criterion_evidence", MEDIA,
        ])
        if requirement:
            scope.append(backlog[row[2]], requirement_col, requirement)
            scope.append(row, 22, requirement)
            scope.append(rtm[requirement], 6, task)
            scope.append(rtm[requirement], 5, row[2])
            sheets["Task Contract Links"]["rows"].append([requirement, task, row[2], "bounded_product_regression", MEDIA])
            edges.append([task, "ADDRESSES", requirement, "bounded_product_regression", source])
    active = lifecycle.active_reviews(root, audit)
    state_rows = sheets["State Transitions"]["rows"]
    historical = {r[0]: r for r in sheets["Execution Register"]["rows"]}
    criterion_by_task = {r["task"]: r for r in media["checks"]}
    pending_proof = ROOT + "dependent-documentary-review.json"
    pending_report = audit.read(root, pending_proof)["tasks"]["XPR-TSK-ASIS-Q01-02"]
    if pending_report["disposition"] != "eligible_for_static_qualification_only_pending_exact_candidate_evidence":
        raise ValueError("Q01-02 residual must be reevaluated")
    waiting = board_rows["XPR-TSK-ASIS-Q01-02"]
    if active.get(waiting[0], {}).get("disposition") != "acceptance_granted":
        waiting[19] = ("Tres rutas (CLI, API y check-only) contrastadas. Faltan los localizadores "
                       "exactos de 11 bitácoras de inc-0019; los 127 resultados siguen como reportados.")
        waiting[24] = "documentary_provenance_pending"
        sheets["Audit Findings"]["rows"].append([
            waiting[0], "Qualified prerequisite; remaining candidate provenance", "open",
            waiting[19], pending_proof, "No bloquear revisión estática; no activar consumidores ni inferir CST.",
        ])
    counts = Counter()
    board["headers"].extend([
        "Execution started evidence", "Criterion completion scope", "Acceptance scope",
        "Reopened in recorded history", "Pending criteria or limits",
        "Verified impediment", "Completion authority", "Independent product criterion verified",
    ])
    for ident, row in board_rows.items():
        state = row[25]
        decision = active.get(ident, {})
        scoped = decision.get("scope")
        latest = [item for item in state_rows if item[2] == ident]
        verdict = decision.get("disposition")
        started = bool(historical[ident][4]) or (
            row[6] == "partial_execution" and row[10] == "materialized")
        if started:
            counts["historically_started"] += 1
        started_here = any(item[5] == "execution_started" for item in latest)
        bounded = bool(verdict in {"qualification_verified", "acceptance_granted"})
        accepted = state == "accepted"
        if accepted:
            counts["accepted_" + scoped] += 1
        if bounded:
            counts["verified_deliverable_scope"] += 1
        reopened = any(item[5] == "work_reopened" for item in latest)
        if reopened:
            counts["reopened"] += 1
        criterion = criterion_by_task.get(ident)
        pending = None if accepted or bounded else row[15]
        impediment = (row[19] if state == "blocked_dependency" or
                      row[24] == "documentary_provenance_pending" else None)
        if impediment:
            counts["verified_impediment"] += 1
        row.extend(["ledger_verified" if started_here else "historically_observed" if started else None,
                    scoped if bounded else None,
                    scoped if accepted else None, "reopened" if reopened else None,
                    pending, impediment, latest[-1][-2] if latest else pending_proof if impediment else MEDIA if criterion else None,
                    criterion["criterion"] if criterion else None])
    summary["completion_control"] = dict(counts)
    summary["completion_control"].update({
        "resolved_dependencies": sum(r[4] == "required_completion_verified"
                                     for r in sheets["Dependencies"]["rows"]),
        "accepted_direct_obligations": sum(r[0].startswith("XPR-COORD-OBL-") and r[3] == "accepted"
                                           for r in sheets["Action Register"]["rows"]),
        "bounded_product_criteria": len(media["checks"]),
    })

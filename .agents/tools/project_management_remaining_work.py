"""Consolida referencias al trabajo pendiente sin sumar universos."""

from collections import Counter
from pathlib import PurePosixPath

import project_management_reconciliation as audit

ACTION = "direct_obligation"
QUALIFICATION_STATES = {"qualification", "blocked"}
ACCEPTED = "accepted"
VALUE_SOURCE = "doc/project-management/planning/backlog/modular-refinement.json"
VALUE_STATES = {"sprint", "future", "superseded", "obsolete", "local_criterion_met", "native_pending"}
VALUE_HEADERS = ("Original purpose", "Current product need", "Value priority", "Value disposition",
                 "Value decision basis", "Current replacement or backlog", "Value evidence",
                 "Residual acceptance criterion", "Verification or qualification", "Assigned executor",
                 "Value next action")
HISTORICAL_COUNTS = {"R": 38, "D": 43, "Q": 21, "C": 6}
OPEN_COUNTS = {"R": 23, "D": 24, "Q": 13, "C": 2}


def project_value_decisions(root, sheets, summary, tasks, items, direct):
    """Añade decisiones de valor sin reescribir autoridad, criterios ni resultados previos."""
    plan = audit.read(root, VALUE_SOURCE).get("product_value_review")
    if not plan:
        return {}
    def front(ident):
        return ident.removeprefix("XPR-TSK-ASIS-")[0]

    if (plan["authority"] != "XPR-COORD-01"
            or plan["scope"] != "operational_value_not_historical_acceptance"
            or Counter(map(front, tasks)) != HISTORICAL_COUNTS):
        raise ValueError("Alcance de conciliación no autorizado")
    audit.git(root, "merge-base", "--is-ancestor", plan["baseline"], "HEAD")
    rows = audit.index_unique(plan["items"], "id")
    current_open = {key for key, item in tasks.items() if item["Current operational state"] != ACCEPTED}
    if (set(rows) - tasks.keys() or current_open - rows.keys()
            or Counter(map(front, rows)) != OPEN_COUNTS):
        raise ValueError("Conciliación no cubre el corte histórico de 62 tareas")
    pbis = {row[0] for row in sheets["Product Backlog"]["rows"]}
    sprint_source = "doc/project-management/planning/backlog/own-distribution-sprint.json"
    sprint_ids = {"SPRINT-OWN-" + item["id"].upper()
                  for item in audit.read(root, sprint_source)["items"]}
    known = tasks.keys() | items.keys() | direct.keys() | pbis | sprint_ids
    decisions = Counter()
    product_sprint = {pbi: [] for pbi in pbis}
    sprint_tasks = {key: [] for key in sorted(sprint_ids)}
    for ident, row in rows.items():
        links = row["links"]
        evidence = row["evidence"]
        decision = row["decision"]
        if (decision not in VALUE_STATES or row["priority"] not in {"P0", "P1", "P2"}
                or row["executor"] != "XPR-COORD-01"
                or any(not row[field].strip() for field in
                       ("purpose", "need", "reason", "acceptance", "test", "next"))
                or not evidence or len(set(evidence)) != len(evidence)
                or ident in links or set(links) - known or len(set(links)) != len(links)
                or (decision == "superseded" and not any(
                    link in items or link in tasks or link in direct or link in sprint_ids for link in links))):
            raise ValueError(f"Disposición de valor inválida: {ident}")
        for locator in evidence:
            path = PurePosixPath(locator)
            candidate = root / path
            if (path.is_absolute() or ".." in path.parts or not candidate.is_file()
                    or not candidate.resolve().is_relative_to(root.resolve())):
                raise ValueError(f"Evidencia de valor inválida: {ident}")
        if ident in current_open:
            decisions[decision] += 1
            if decision == "sprint":
                product_sprint[tasks[ident]["PBI"]].append(ident)
                for link in links:
                    if link in sprint_tasks:
                        sprint_tasks[link].append(ident)
        for link in links:
            sheets["Traceability Matrix"]["rows"].append(
                [ident, "VALUE_SCOPE", link, "not_historical_acceptance", VALUE_SOURCE])
    board = sheets["Task Board"]
    board["headers"].extend(VALUE_HEADERS)
    for task in board["rows"]:
        review = rows.get(task[0])
        if not review:
            task.extend([None] * len(VALUE_HEADERS))
            continue
        task.extend([review["purpose"], review["need"], review["priority"], review["decision"], review["reason"],
                     " | ".join(review["links"]), " | ".join(review["evidence"]), review["acceptance"],
                     review["test"], review["executor"], review["next"]])
    product = sheets["Product Backlog"]
    product["headers"].append("Historical tasks supporting current sprint")
    for row in product["rows"]:
        row.append(" | ".join(product_sprint[row[0]]))
    summary["product_value_review"] = {
        "baseline_evaluated": len(rows), "current_evaluated_without_acceptance": len(current_open),
        "by_disposition": {key: decisions[key] for key in sorted(VALUE_STATES)},
        "sprint_tasks": sprint_tasks,
    }
    return rows


def named_rows(sheet):
    """Evita depender de la ubicación física de una columna."""
    return (dict(zip(sheet["headers"], row, strict=True)) for row in sheet["rows"])


def apply(root, sheets, summary):
    if "Modular Backlog" not in sheets or not summary["modular_backlog"]["workstreams"]:
        return
    tasks = audit.index_unique(named_rows(sheets["Task Board"]), "Task ID")
    historical = tasks.values()
    if len(tasks) != 108:
        raise ValueError("Historical scope differs in Remaining Work")
    items = audit.index_unique(named_rows(sheets["Modular Backlog"]), "Work key")
    eligible = [row for row in items.values() if row["Planning kind"] == "increment"]
    direct = audit.index_unique(
        (row for row in named_rows(sheets["Action Register"]) if row["Record kind"] == ACTION), "ID")
    native = [r for r in direct.values() if r["State"] in QUALIFICATION_STATES]
    if set(tasks) & (set(items) | set(direct)) or set(items) & set(direct):
        raise ValueError("Remaining Work identities are not independent")
    if len(direct) != 5 or direct["XPR-COORD-OBL-DOC"]["State"] != ACCEPTED:
        raise ValueError("The direct obligation population or documentary closure changed")
    review = project_value_decisions(root, sheets, summary, tasks, items, direct)
    rows = []
    for r in historical:
        if r["Current operational state"] == ACCEPTED:
            continue
        value = review.get(r["Task ID"])
        rows.append(["historical_open", r["Task ID"], r["Title"],
                     value["decision"] if value else r["Current operational state"],
                     r["Current owner"], value["executor"] if value else "Consultar asignación en Task Board",
                     value["priority"] if value else r["Priority"], r["PBI"],
                     r["Dependencies"], value["acceptance"] if value else r["Acceptance criteria"],
                     value["test"] if value else "Consultar Test Cases y RTM",
                     " | ".join(value["evidence"]) if value else r["Evidence refs"],
                     value["next"] if value else r["Next action"], r["Source"], "Task Board"])
    historical_open = len(rows)
    for r in eligible:
        rows.append(["modular_increment", r["Work key"], r["Task"], r["State"], r["Owner"],
                     r["Executor"], r["Priority"], r["PBI"], r["Modular dependencies"],
                     r["Done criteria"], r["Test"], r["Evidence"], r["Disposition"],
                     r["Context"], "Modular Backlog"])
        # Un vínculo de alcance no modifica aceptación ni acredita cobertura.
        sheets["Traceability Matrix"]["rows"].append([
            r["Work key"], "REFINES_SCOPE", r["Historical parent task"], "modular_increment", r["Source"]])
    for r in native:
        context = {
            "XPR-COORD-OBL-D05": "ACL en REVIEW; conservar cierre de corte abrupto.",
            "XPR-COORD-OBL-D02-R02": "Socket, scheduler y STOP nativos; no repetir modelos.",
            "XPR-COORD-OBL-PROFILES": "Perfiles de construcción y X02, sin activar consumidores.",
            "XPR-COORD-OBL-NATIVE": "Autonomía Roku física y STA N04/N06/N07/N08; no repetir 0007.",
        }[r["ID"]]
        rows.append(["qualification_scope", r["ID"], r["Topic"], r["State"], r["Owner"],
                     "Coordinación; ejecución nativa requiere autoridad", None, r["PBI"], None,
                     r["Acceptance"], context, r["Source"], r["Next action"], r["Source"], "Action Register"])
    sheets["Remaining Work"] = {
        "headers": ["Population", "Existing identity", "Title", "Effective state", "Owner", "Executor",
                    "Priority", "PBI", "Dependencies", "Completion criterion", "Test or qualification",
                    "Evidence", "Disposition or next action", "Authority or context", "Deduplication source"],
        "rows": rows,
        "note": ("Vista de seguimiento por población, no total aditivo. No reabre cierres aceptados ni "
                 "convierte una cualificación en una nueva tarea. C06 permanece activa con Quality Gate."),
    }
    summary["remaining_work"] = {
        "historical_open": historical_open, "historical_total": len(historical),
        "modular_increments": len(eligible), "qualification_scopes": len(native),
        "documentary_closure_retained": direct["XPR-COORD-OBL-DOC"]["ID"],
    }

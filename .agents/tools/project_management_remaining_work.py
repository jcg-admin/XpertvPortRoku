"""Consolida referencias al trabajo pendiente sin sumar universos."""

import project_management_reconciliation as audit

ACTION = "direct_obligation"
QUALIFICATION_STATES = {"qualification", "blocked"}
ACCEPTED = "accepted"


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
    rows = []
    for r in historical:
        if r["Current operational state"] == ACCEPTED:
            continue
        rows.append(["historical_open", r["Task ID"], r["Title"], r["Current operational state"],
                     r["Current owner"], "Consultar asignación en Task Board", r["Priority"], r["PBI"],
                     r["Dependencies"], r["Acceptance criteria"], "Consultar Test Cases y RTM",
                     r["Evidence refs"], r["Next action"], r["Source"], "Task Board"])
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

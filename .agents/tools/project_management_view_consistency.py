"""Concilia vistas vigentes por claves sin reescribir registros históricos."""

import project_management_reconciliation as audit

LEDGER = "doc/project-management/planning/quality/operational-transition-ledger.json"


def apply(root, sheets, summary):
    """Proyecta alcance y evidencia preservando la separación entre vistas."""
    board = sheets["Task Board"]
    task_data = {row[0]: dict(zip(board["headers"], row, strict=True)) for row in board["rows"]}
    execution = sheets["Execution Register"]
    execution["headers"][12] = "Historical acceptance granted"
    execution["headers"].extend(["Current operational state", "Scoped acceptance", "Decision authority"])
    for row in execution["rows"]:
        decision = task_data[row[0]]
        row.extend(decision[key] for key in ("Current operational state", "Acceptance scope", "Completion authority"))

    names = {"Snapshot source": "Historical snapshot source", "Snapshot Git HEAD": "Historical snapshot Git HEAD",
             "Data cutoff": "Historical data cutoff", "Source cut disposition": "Original audit cut disposition",
             "Required live ancestor": "Original audit requested ancestor"}
    for row in sheets["Project Information"]["rows"]:
        row[0] = names.get(row[0], row[0])
    sheets["Project Information"]["rows"].append([
        "Current scoped task acceptance", str(summary["operational"]["states"].get("accepted", 0)), LEDGER,
    ])
    for row in sheets["Deliverables"]["rows"]:
        if row[1] == "versioned_operational_transitions":
            row[2] = audit.git(root, "log", "-1", "--format=%H", "--", LEDGER).decode().strip()
    sheets["Deliverables"]["headers"].append("Record population")
    for row in sheets["Deliverables"]["rows"]:
        row.append("historical_intake" if row[1] == "integrated_local_not_accepted" else "scoped_control")
    for key in ("Implementation", "Qualification", "Validity", "Availability"):
        board["headers"][board["headers"].index(key)] = f"Source-derived {key.lower()}"

    action = sheets["Action Register"]
    action["headers"].append("Record kind")
    for row in action["rows"]:
        row.append("direct_obligation" if row[0].startswith("XPR-COORD-OBL-") else "historical_action")
    d05 = next(row for row in action["rows"] if row[0] == "XPR-COORD-OBL-D05")
    if d05[3] != "qualification":
        raise ValueError("Reevaluate the D05 native boundary before changing its obligation")
    source = "doc/project-management/planning/quality/recovered-acceptance.json"
    for suffix, contract in (
        ("01", "Mapa estático de entrada, colas, dueños y cierre"),
        ("02", "Custodia documental de arneses y clasificación de oráculos"),
        ("03", "Plan STA por obligación; N04/N06/N07/N08 siguen pendientes nativos"),
    ):
        key = f"XPR-TSK-ASIS-D05-{suffix}"
        if task_data[key]["Acceptance scope"] != "documentary_deliverable":
            raise ValueError(f"D05 documentary authority changed: {key}")
        sheets["Deliverables"]["rows"].append([
            f"{key}: {contract}", "accepted_documentary_deliverable",
            audit.git(root, "log", "-1", "--format=%H", "--", source).decode().strip(),
            f"{source}#/reviews/{key}", "documentary_not_native",
        ])
    if sum(row[-1] == "direct_obligation" for row in action["rows"]) != 5:
        raise ValueError("Historical recovery action changes obligation denominator")

    rtm = sheets["Operational RTM"]
    rtm["headers"].extend(["Scoped task decisions", "Requirement acceptance"])
    lookup = {}
    for row in rtm["rows"]:
        key = row[0]
        individual = len(row[8].split(" | ")) if row[8] else 0
        linked = [task_data[t] for t in (row[6] or "").split(" | ") if t in task_data]
        accepted = [f"{t['Task ID']}: {t['Acceptance scope']}" for t in linked if t["Acceptance scope"]]
        row.extend([" | ".join(accepted) or None, "not_granted"])
        lookup[key] = (individual, row[10], row[12])
    coverage = sheets["Coverage Report"]
    coverage["headers"].extend(["Individual links in current RTM", "Scope of evidence", "Requirement acceptance"])
    for row in coverage["rows"]:
        count, evidence, boundary = lookup.get(row[0], (0, None, None))
        row.extend([count, boundary, "not_granted"])
        if count:
            row[3] = f"{count} vínculo(s) individual(es) en RTM; alcance acotado."
    for row in sheets["Audit Findings"]["rows"]:
        if row[1] == "Requirement test linkage" and row[0] in lookup:
            count, evidence, boundary = lookup[row[0]]
            if count:
                row[2] = "resolved_bounded_linkage"
                row[3] = f"RTM registra {count} vínculo(s) individual(es). {boundary}"
                row[4] = evidence or row[4]
                row[5] = "Conservar el vínculo acotado; no declarar conformidad completa."
        elif row[1] == "Historical schema projection" and row[0] in task_data:
            decision = task_data[row[0]]
            if decision["Acceptance scope"]:
                row[5] = f"Conservar ambas versiones; aceptación vigente sólo {decision['Acceptance scope']}."

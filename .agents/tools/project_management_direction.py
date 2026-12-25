"""Conserva autoridad histórica y proyecta la ruta crítica vigente por separado."""

import csv
import json

import project_management_reconciliation as audit

SOURCE = "doc/project-management/planning/quality/c06-operational-scope.json"
BASELINE = "63ded0740cc47101d268ea049c22f637c6503e0b"
REGISTER = "doc/project-management/planning/backlog/execution-register.json"
C06 = "XPR-TSK-ASIS-C06-01"
C01 = "XPR-TSK-ASIS-C01-01"
C05 = "XPR-TSK-ASIS-C05-01"
ALLOWED_EDGE = C06, C01
DESIGN = ".agents/workspace/agent-engineering/runs/coord-c05-design/capacity_matrix.tsv"


def read_direction(root):
    """Rechaza exenciones genéricas, cambios históricos y bases ajenas."""
    policy = audit.read(root, SOURCE)
    actor = policy["authority"]
    preserved = policy["historical"]
    operational = policy["operational"]
    if (policy["base_revision"] != BASELINE or policy["task"] != C06
            or actor["role"] != "Dirección" or actor["issued_at"] != "2026-12-25T14:01:26-06:00"
            or not actor["message"].startswith("Sentinel_")
            or policy["excluded_dependency"] != list(ALLOWED_EDGE)
            or preserved != {"inventory_population": 91, "inventory_reconciled": False,
                             "c01_accepted": False, "rewrite_history": False}
            or operational["required"] != [C05] or operational["accepted"]
            or operational["deployment_authorized"] or operational["new_assignments"]):
        raise ValueError("Unsupported C06 direction")
    audit.git(root, "merge-base", "--is-ancestor", BASELINE, "HEAD")
    raw = audit.git(root, "show", f"{BASELINE}:{REGISTER}")
    if raw != (root / REGISTER).read_bytes():
        raise ValueError("Direction cannot rewrite historical execution data")
    original = audit.index_unique(json.loads(raw)["tasks"])
    if original[C06]["dependencies"] != [C01, C05] or original[C01]["acceptance_granted"]:
        raise ValueError("Historical C06 dependencies differ")
    design = audit.git(root, "show", f"{BASELINE}:{DESIGN}")
    if audit.digest(design) != operational["design_sha256"]:
        raise ValueError("Original C05 capacity matrix differs")
    entries = list(csv.DictReader(design.decode().splitlines(), delimiter="\t"))
    rows = operational["capabilities"]
    if (len(entries) != 8 or len(rows) != 8
            or [r["capability"] for r in rows] != [r["capacidad"] for r in entries]
            or any(not r["observable_gate"] or not r["next_test"]
                   or r["scope"] not in {"local", "local_and_physical", "separate_authorization"} for r in rows)
            or not operational["criteria"]):
        raise ValueError("Incomplete operational C06 criteria")
    return policy


def apply(root, sheets, summary, policy):
    """Conserva el impedimento original fuera del trabajo de ingeniería."""
    board = {row[0]: row for row in sheets["Task Board"]["rows"]}
    key = C06
    row = board[key]
    current = policy["operational"]
    row[19] = ("Ingeniería local habilitada por Dirección. C01 y las 91 entradas se conservan "
               "pendientes fuera de ruta crítica. Siguiente: inicio, cambios de productor y recuperación.")
    row[20] = " | ".join(filter(None, [row[20], SOURCE]))
    row[30] = " | ".join(current["criteria"])
    # La bitácora de la tarea histórica se conserva; no inferir aceptación.
    row[31] = None
    sheets["Task Board"]["headers"].append("Engineering admission")
    for record in sheets["Task Board"]["rows"]:
        record.append("authorized_by_direction" if record[0] == key else None)
    for pbi_row in sheets["Product Backlog"]["rows"]:
        if pbi_row[0] == "XPR-PBI-ASIS-C06":
            headings = sheets["Product Backlog"]["headers"]
            pbi_row[headings.index("PBI outstanding condition")] = row[19]
            pbi_row[headings.index("PBI prerequisites")] = "XPR-PBI-ASIS-C05"
    raw = (root / SOURCE).read_bytes()
    sheets["Evidence Register"]["rows"].append([
        key, "Direction: current operational scope", SOURCE, audit.digest(raw), len(raw),
        "Dirección", BASELINE, "available", "indexed_bytes", "authority_not_test", SOURCE,
    ])
    sheets["Traceability Matrix"]["rows"].append([
        SOURCE, "EVIDENCES", key, "management_authority_not_test", SOURCE,
    ])
    historical_pending = summary["c06_entry"].pop("mandatory_pending")
    summary["c06_entry"].update({"engineering_admission": "authorized",
                                "historical_documentary_pending": historical_pending,
                                "operational_required": [C05], "operational_pending": [],
                                "accepted": False})

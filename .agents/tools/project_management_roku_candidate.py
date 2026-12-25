"""Registra el ZIP de producto sin convertir preparación en ejecución física."""

import project_management_reconciliation as audit

RUN = ".agents/workspace/product-characterization/runs/coord-roku-only-candidate/"
SOURCE = RUN + "delivery.json"
TASK = "XPR-TSK-ASIS-C06-01"
KEY = "XPR-REQ-TOBE-ROKU-AUTONOMY"
PBI = "XPR-PBI-ASIS-C06"


def read_candidate(root):
    """Exige procedencia comprobable, evidencia local y casos exactos pendientes."""
    result = audit.read(root, SOURCE)
    proof = audit.read(root, RUN + "build-proof.json")
    audit.git(root, "merge-base", "--is-ancestor", result["source_revision"], "HEAD")
    probes = (root / (RUN + "candidate-probes.log")).read_bytes()
    baseline = {"startup_pass": 8, "routing_pass": 26, "baseline_pass": 362, "baseline_fail": 0}
    if (result["priority"] != "P0" or result["acceptance"] != "not_granted"
            or result["physical_cases"] != {f"RO-{i:02}": "NOT_RUN" for i in range(1, 14)}
            or result["deterministic_builds"] != 2 or result["roundtrip_verified"] is not True
            or result["local"] != baseline or result["entries"] != len(proof["files"])
            or proof["source_revision"] != result["source_revision"]
            or proof["candidate_sha256"] != result["sha256"] or proof["candidate_bytes"] != result["bytes"]
            or proof["native"] != "NOT_RUN" or proof["network"] is not False
            or result["probe_sha256"] != audit.digest(probes)
            or result["proof_sha256"] != audit.digest((root / (RUN + "build-proof.json")).read_bytes())
            or probes.count(b"\nPASS ") != 34 or b"\nFAIL " in probes):
        raise ValueError("Unverified Roku candidate or inflated physical result")
    return result


def apply(root, sheets, summary):
    """Agrega el corte de implementación P0 conservando los cinco criterios abiertos."""
    data = read_candidate(root)
    revision = data["source_revision"]
    locator = "Library:" + data["library_file_id"]
    sheets["Evidence Register"]["rows"].append([
        TASK, data["candidate"], locator, data["sha256"], data["bytes"], "XPR-COORD-01",
        revision, "available", "custody_verified", "product_candidate_prepared", SOURCE,
    ])
    sheets["Traceability Matrix"]["rows"].append([
        locator, "EXERCISES_SCOPE", KEY, "prepared_not_accepted", SOURCE,
    ])
    sheets["Deliverables"]["rows"].append([
        data["candidate"], "ready_for_manual_sideload_not_run", revision, SOURCE, "product_candidate",
    ])
    sheets["References"]["rows"].append(["roku_only_candidate_delivered", data["candidate"], SOURCE])
    for case in data["physical_cases"]:
        sheets["References"]["rows"].append(["roku_only_product_not_run", case, SOURCE])

    next_step = ("P0: ZIP Roku-only 0001 entregado para sideload manual. "
                 "Ejecutar 13 casos del canal completo y resolver hallazgos sin "
                 "contabilizar los controles estáticos como ejecución física.")
    backlog = sheets["Product Backlog"]
    pbi = next(item for item in backlog["rows"] if item[0] == PBI)
    pbi[backlog["headers"].index("PBI outstanding condition")] = next_step
    row = next(item for item in sheets["Task Board"]["rows"] if item[0] == TASK)
    row[19] = next_step
    row[20] += " | " + SOURCE
    trace = next(item for item in sheets["Operational RTM"]["rows"] if item[0] == KEY)
    trace[10] += " | " + SOURCE
    trace[12] += " Candidato completo 2.0.50 preparado; trece casos físicos NOT_RUN."
    summary["roku_only_candidate"] = {"delivered": 1, "physical_not_run": 13,
                                      "local_checks": 34, "native_accepted": 0}

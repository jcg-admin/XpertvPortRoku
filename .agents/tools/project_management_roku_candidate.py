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


RUN_NEXT = ".agents/workspace/product-characterization/runs/coord-roku-only-0002/"
PHYSICAL = RUN_NEXT + "physical-observation-0001.json"
DELIVERY_NEXT = RUN_NEXT + "delivery.json"


def apply_physical_and_successor(root, sheets, summary):
    """Separa la evidencia del paquete instalado y la regresión del sucesor."""
    physical = audit.read(root, PHYSICAL)
    result = audit.read(root, DELIVERY_NEXT)
    original = audit.read(root, SOURCE)
    proof = audit.read(root, RUN_NEXT + "build-proof.json")
    audit.git(root, "merge-base", "--is-ancestor", physical["deployment_revision"], result["source_revision"])
    audit.git(root, "merge-base", "--is-ancestor", result["source_revision"], "HEAD")
    partial = physical["partial_matrix"]
    if (physical["message"] != "Sentinel_60eece19a0a4819192e325a1339518f2"
            or physical["authority"] != "Dirección" or physical["diagnostic_server"] != "stopped"
            or physical["installation"] != "observed" or physical["sha256"] != original["sha256"]
            or physical["complete_functional_acceptance"] is not False
            or physical["criteria_autonomy_accepted"] != 0
            or set(partial) != {"RO-01", "RO-03", "RO-04", "RO-05", "RO-12", "RO-13"}
            or any(not detail for detail in partial.values())):
        raise ValueError("Unverified physical scope or inflated acceptance for Roku-only 0001")
    files = result["evidence_sha256"]
    if (result["profile_version"] != "2.0.51" or result["acceptance"] != "not_granted"
            or result["physical_cases"] != {f"RO-{i:02}": "NOT_RUN" for i in range(1, 15)}
            or result["reproducible_builds"] != 2 or result["roundtrip_verified"] is not True
            or proof["candidate_sha256"] != result["sha256"] or proof["source_revision"] != result["source_revision"]
            or proof["native"] != "NOT_RUN" or proof["network"] is not False
            or set(files) != {"transition-red.log", "transition-green.log", "previous-probes.log", "build-proof.json"}
            or any(audit.digest((root / (RUN_NEXT + name)).read_bytes()) != digest for name, digest in files.items())):
        raise ValueError("Unverified Roku-only 0002 package or physical execution attributed to it")
    for name, passes, fails in (("transition-red.log", 3, 15), ("transition-green.log", 18, 0),
                                ("previous-probes.log", 34, 0)):
        data = (root / (RUN_NEXT + name)).read_bytes()
        rows = data.splitlines()
        if (sum(row.startswith(b"PASS ") for row in rows) != passes
                or sum(row.startswith(b"FAIL ") for row in rows) != fails):
            raise ValueError("Unexpected Roku-only regression verification")

    refs = sheets["References"]["rows"]
    for row in refs:
        if row[0] == "roku_only_product_not_run" and row[2] == SOURCE:
            row[0] = ("roku_only_0001_observed_partial" if row[1] in partial
                      else "roku_only_0001_not_accredited")
            row[2] = PHYSICAL
            if row[1] in partial:
                row[1] += " | " + partial[row[1]]
    refs.append(["roku_only_0001_installed", original["candidate"], PHYSICAL])
    refs.append(["roku_only_candidate_delivered", result["name"], DELIVERY_NEXT])
    for case in result["physical_cases"]:
        refs.append(["roku_only_product_not_run", case, DELIVERY_NEXT])
    absolute = (root / PHYSICAL).read_bytes()
    evidence = sheets["Evidence Register"]["rows"]
    evidence.append([
        TASK, "Acta física parcial de Roku-only 0001", PHYSICAL, audit.digest(absolute), len(absolute),
        "Dirección", physical["deployment_revision"], "available", "direction_attestation",
        "product_physical_partial", PHYSICAL,
    ])
    revision = result["source_revision"]
    locator = "Library:" + result["source_library_id"]
    evidence.append([
        TASK, result["name"], locator, result["sha256"], result["bytes"], "XPR-COORD-01",
        revision, "available", "custody_verified", "product_candidate_prepared", DELIVERY_NEXT,
    ])
    trace = sheets["Traceability Matrix"]["rows"]
    trace.append([PHYSICAL, "EXERCISES_SCOPE", KEY, "observed_partial", PHYSICAL])
    trace.append([locator, "EXERCISES_SCOPE", KEY, "prepared_not_accepted", DELIVERY_NEXT])
    deliverables = sheets["Deliverables"]["rows"]
    row = next(row for row in deliverables if row[0] == original["candidate"])
    row[1] = "installed_physical_partial"
    deliverables.append([result["name"], "ready_for_manual_sideload_not_run", revision,
                         DELIVERY_NEXT, "product_candidate"])
    sheets["Audit Findings"]["rows"].append([
        KEY, "Aviso de compatibilidad, ayuda VOD-005 y transición entre títulos",
        "fixed_local_pending_native", "0002 corrige texto y propiedad del aviso; no acredita "
        "la entrega tardía de errores del reproductor nativo.", DELIVERY_NEXT,
        "Ejecutar RO-14; confirmar que un título compatible no hereda el aviso.",
    ])
    next_step = ("P0: ejecutar RO-14 en 0002 y continuar C06. En 0001 se observaron arranque, "
                 "navegación, catálogo, búsqueda, episodios, TV visual, HEVC incompatible y Ajustes. "
                 "Audio, VOD compatible y autonomía completa siguen sin acreditación.")
    backlog = sheets["Product Backlog"]
    pbi = next(item for item in backlog["rows"] if item[0] == PBI)
    pbi[backlog["headers"].index("PBI outstanding condition")] = next_step
    task = next(item for item in sheets["Task Board"]["rows"] if item[0] == TASK)
    task[19] = next_step
    task[20] += " | " + PHYSICAL + " | " + DELIVERY_NEXT
    rtm = next(item for item in sheets["Operational RTM"]["rows"] if item[0] == KEY)
    rtm[10] += " | " + PHYSICAL + " | " + DELIVERY_NEXT
    rtm[12] = ("0001: instalación y seis casos con evidencia parcial; no hay aceptación integral. "
               "0002: catorce casos físicos NOT_RUN. Los cinco criterios de autonomía siguen abiertos.")
    summary["roku_only_candidate"] = {"delivered": 2, "physical_not_run": 14,
                                      "local_checks": 52, "native_accepted": 0,
                                      "physically_installed": 1, "observed_partial": 6}

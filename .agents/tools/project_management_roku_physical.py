"""Proyecta observaciones físicas sin adjudicar el canal productivo."""

import project_management_reconciliation as audit

SOURCE = "doc/project-management/planning/quality/roku-physical-diagnostic-return.json"
DELIVERY = (".agents/workspace/product-characterization/runs/coord-roku-physical/"
            "followup-delivery.json")
TASK = "XPR-TSK-ASIS-C06-01"
KEY = "XPR-REQ-TOBE-ROKU-AUTONOMY"
EXPECTED = {
    "ROKU-LAN-HLS-VIDEO": ("latency", "open", "Carga prolongada"),
    "ROKU-LAN-HLS-AV": ("audio", "unconfirmed", "Audio sin confirmar"),
    "ROKU-LAN-TS-AV": ("audio", "unconfirmed", "Audio sin confirmar"),
    "ROKU-LAN-SUBRIP": ("subtitle_display", "unconfirmed", "Subtítulos sin confirmar"),
}


def validate(receipt):
    """Impide que el transporte, los cuadros visibles o la descarga den aceptación."""
    http, cases = receipt["http"], receipt["cases"]
    if (receipt["authority"] != "Dirección"
            or receipt["message"] != "Sentinel_af5cc4c10f24819182bd5d3d76cfee63"
            or receipt["scope"] != "diagnostic_video_node"
            or receipt["evidence_level"] != "direction_attestation"
            or receipt["originals_ingested"] is not False
            or receipt["functional_acceptance"] is not False
            or receipt["physical_autonomy_criteria_met"] != 0
            or set(cases) != set(EXPECTED)
            or http != {"total": 50, "200": 39, "206": 11, "errors": 0}
            or cases["ROKU-LAN-SUBRIP"]["subtitle_download"] != "observed"
            or any(cases[key]["visual"] != "observed" or cases[key][field] != value
                   for key, (field, value, _) in EXPECTED.items())):
        raise ValueError("Invalid Roku physical diagnostic scope")


def apply(root, sheets, summary):
    """Actualiza la ejecución del kit sin alterar los criterios físicos de C06."""
    data = audit.read(root, SOURCE)
    validate(data)
    revision = data["revision"]
    audit.git(root, "merge-base", "--is-ancestor", revision, "HEAD")
    readiness = summary["hybrid_readiness"]
    kit = readiness["kits"]["roku_lan"]
    evidence = sheets["Evidence Register"]["rows"]
    row = next(item for item in evidence if item[1] == kit["archive"])
    if row[3] != data["kit_sha256"] or row[9] != "prepared_native_not_run":
        raise ValueError("Physical observation does not identify the prepared kit")
    row[9] = "physical_diagnostic_observed"
    kit.update(executed=4, accepted=0, scope=data["scope"])
    readiness["kits_not_run"] -= 1
    trace = sheets["Traceability Matrix"]["rows"]
    for item in trace:
        if item[0] == row[2] and item[1] == "EVIDENCES":
            item[3] = row[9]

    raw = (root / SOURCE).read_bytes()
    evidence.append([TASK, "Observaciones físicas de Dirección", SOURCE, audit.digest(raw),
                     len(raw), "Dirección", revision, "available", "direction_attestation",
                     "physical_diagnostic_bounded", SOURCE])
    trace.append([SOURCE, "EXERCISES_SCOPE", KEY, "physical_diagnostic_bounded", SOURCE])
    refs = sheets["References"]["rows"]
    for key, (_, _, label) in EXPECTED.items():
        refs.append(["roku_diagnostic_visual", key, SOURCE])
        refs.append(["roku_diagnostic_open", f"{key} | {label}", SOURCE])
    refs.append(["roku_diagnostic_transport", "50 HTTP: 39 × 200 y 11 × 206; cero errores HTTP", SOURCE])

    rtm = next(item for item in sheets["Operational RTM"]["rows"] if item[0] == KEY)
    rtm[10] += " | " + SOURCE
    rtm[12] = ("Diagnóstico físico parcial del nodo Video; no verifica los cinco criterios "
               "del canal productivo ni autenticación Portal.")
    outstanding = ("Diagnóstico Roku ejecutado: carga HLS sin audio abierta; confirmar audio y "
                   "subtítulos. SrtTask, VodDurTask y autonomía del canal siguen pendientes.")
    backlog = sheets["Product Backlog"]
    pbi = next(item for item in backlog["rows"] if item[0] == "XPR-PBI-ASIS-C06")
    pbi[backlog["headers"].index("PBI outstanding condition")] += " | " + outstanding
    task = next(item for item in sheets["Task Board"]["rows"] if item[0] == TASK)
    task[19] += " | " + outstanding
    action = next(item for item in sheets["Action Register"]["rows"]
                  if item[0] == "XPR-COORD-OBL-NATIVE")
    action[7] += " | " + outstanding
    action[8] += " | " + SOURCE
    sheets["Audit Findings"]["rows"].append([
        "ROKU-LAN-HLS-VIDEO", "Carga prolongada antes de reproducir HLS sin audio", "open",
        "Dirección observó video alrededor del segundo 183; aún no se atribuye causa.",
        SOURCE, "Contrastar un par HLS equivalente con y sin AAC y correlacionar tiempos HTTP.",
    ])
    followup = audit.read(root, DELIVERY)
    source = followup["source_revision"]
    audit.git(root, "merge-base", "--is-ancestor", source, "HEAD")
    if (set(followup["cases"]) != set(EXPECTED)
            or followup["native_status"] != "NOT_RUN"
            or followup["case_scope"] != "physical_diagnostic_followup"
            or followup["custody_verified"] is not True
            or followup["isolated_loopback_checks"] != 18):
        raise ValueError("Roku follow-up preparation cannot confer physical acceptance")
    locator = "Library:" + followup["library_file_id"]
    evidence.append([TASK, followup["archive"], locator, followup["sha256"], followup["bytes"],
                     "XPR-COORD-01", source, "available", "custody_verified",
                     "prepared_native_not_run", DELIVERY])
    trace.append([locator, "EVIDENCES", TASK, "prepared_native_not_run", DELIVERY])
    readiness["kits_not_run"] += 1
    readiness["kits"]["roku_lan_followup"] = {
        "prepared": 4, "executed": 0, "archive": followup["archive"],
    }
    task[20] = " | ".join(filter(None, [task[20], SOURCE, DELIVERY]))
    summary["roku_physical_diagnostic"] = {
        "executed": 4, "visual_observed": 4, "cases_open": 4, "accepted": 0,
        "http": data["http"],
    }

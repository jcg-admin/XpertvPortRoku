"""Proyecta los controles Portal migrados sin duplicar campañas."""

from pathlib import Path
import json

import project_management_reconciliation as audit

CONTROL = (".agents/workspace/product-characterization/runs/"
           "coord-portal-continuation/receipt.json")
C06 = "XPR-TSK-ASIS-C06-01"
C02 = "XPR-PBI-ASIS-C02"
LOCAL = "portal_permanent_control"
CASES = {
    "catalog-page-retry": {"network", "malformed", "missing", "stale"},
    "poster-provenance": {
        "E36 public poster origin ordering",
        "E37 other poster paths do not change origin",
        "E38 poster scheme preserved and URLs deduplicated",
    },
    "session-renewal": {
        "renewed callback consumes signal and replaces task",
        "retired task error preserves catalogue",
        "off-section error preserves catalogue",
        "active task error renders once",
    },
}


def checked(root, ref):
    """Comprueba que la evidencia corresponda al recibo."""
    raw = (root / ref["path"]).read_bytes()
    if (len(raw), audit.digest(raw)) != (ref["bytes"], ref["sha256"]):
        raise ValueError("Changed Portal continuation evidence")
    return raw


def current_cases(raw):
    """Exige resultados individuales, un inventario exacto y aserciones concordantes."""
    results = []
    observed = {key: set() for key in CASES}
    ended = []
    suite = None
    for line, text in enumerate(raw.decode().splitlines(), 1):
        if text.startswith("SUITE "):
            suite = text.removeprefix("SUITE ")
        elif suite in CASES and text == "FAILURES= 0":
            ended.append(suite)
        elif suite in CASES:
            if not text.startswith("PASS "):
                raise ValueError("Unexpected Portal verdict")
            item = json.loads(text[5:])
            label = item["label"]
            if item["actual"] != item["expected"] or label in observed[suite]:
                raise ValueError("Inconsistent Portal verdict")
            observed[suite].add(label)
            results.append((suite, line, item))
    if observed != CASES or ended != sorted(CASES):
        raise ValueError("Incomplete Portal suite")
    return results


def apply(root: Path, sheets, summary):
    """Vincula los controles ejecutados al alcance autorizado y no a una aceptación."""
    receipt = audit.read(root, CONTROL)
    revision = receipt["source_revision"]
    audit.git(root, "merge-base", "--is-ancestor", revision, "HEAD")
    if receipt["native_executed"] or receipt["new_campaign_rows"]:
        raise ValueError("Portal continuation is not native qualification")
    if set(receipt["fixtures"]) != set(CASES):
        raise ValueError("Missing permanent Portal fixture")
    for ref in [receipt["runner"], *receipt["fixtures"].values(),
                receipt["historical_red"], *receipt["repeated_integrations"]]:
        checked(root, ref)
    prior = Path(CONTROL).parent.parent / "coord-hybrid-recheck"
    expected = [(prior / name).as_posix() for name in ("hls-loopback.json", "portal-loopback.json")]
    repeated = receipt["repeated_integrations"]
    if len(repeated) != 2 or any(checked(root, rep) != (root / original).read_bytes()
                                 for rep, original in zip(repeated, expected)):
        raise ValueError("Repeated integration should not expand the historical population")
    ids = []
    for ref in receipt["historic_portal"]:
        record = json.loads(checked(root, ref))
        if record["network_calls"] != 0 or any(not row["passed"] for row in record["cases"]):
            raise ValueError("Historical Portal receipt scope differs")
        ids.extend(row["id"] for row in record["cases"])
    if (ids != [f"E{i:02d}" for i in range(1, 39)]
            or receipt["replayed_migrations"] != ["E36", "E37", "E38"]
            or receipt["equivalent_prior"] != ["E05"]):
        raise ValueError("Historical Portal population differs")
    log = receipt["pass_log"]
    results = current_cases(checked(root, log))
    for suite, line, row in results:
        owner = C06 if suite == "session-renewal" else C02
        sheets["Directed Results"]["rows"].append([
            suite, row["label"], "characterization", "PASS", LOCAL,
            "directed_nonadditive", revision, f"{log['path']}:{line}",
            log["sha256"], str(row["expected"]), str(row["actual"]), owner,
            CONTROL, "NOT_RUN", "excluded",
        ])
    for owner in (C02, C06):
        sheets["Evidence Register"]["rows"].append([
            owner, "Portal permanent regressions", log["path"], log["sha256"], log["bytes"],
            "XPR-COORD-01", revision, "available", "verified_local_scope", LOCAL, CONTROL,
        ])
        sheets["Traceability Matrix"]["rows"].append([
            log["path"], "EXERCISES_SCOPE", owner, LOCAL, CONTROL,
        ])
    board = next(row for row in sheets["Task Board"]["rows"] if row[0] == C06)
    board[19] = ("Ingeniería activa. Aviso VOD integrado; renovación local verificada. "
                 "Inicio y reproducción del canal completo aún sin cualificación física. "
                 "D05 y Roku diagnóstico entregados, ejecución pendiente. "
                 "C01 y las 91 entradas siguen pendientes fuera de ruta crítica.")
    board[20] = " | ".join(filter(None, [board[20], log["path"]]))
    backlog = sheets["Product Backlog"]
    parent = next(row for row in backlog["rows"] if row[0] == "XPR-PBI-ASIS-C06")
    parent[backlog["headers"].index("PBI outstanding condition")] = board[19]
    summary["audit_populations"]["directed_phase_records"] = len(sheets["Directed Results"]["rows"])
    summary["portal_continuation"] = {
        "permanent_pass": len(results), "historic": len(ids), "migrated": 3,
        "equivalent_prior": 1, "additional_campaign_cases": 0, "native": "NOT_RUN",
    }
    component_kit = receipt["component_kit"]
    local = component_kit["local"]
    observed = json.loads(checked(root, local))
    if (observed["loopback_http_pass"] != 5 or observed["production_helper_duration_seconds"] != 71
            or [row["t"] for row in observed["production_helper_srt_cues"]] != ["LAB UNO", "LAB DOS"]
            or observed["native_scenegraph"] != "NOT_RUN" or observed["product_startup"] != "NOT_RUN"
            or component_kit["execution"] != "NOT_RUN"
            or set(component_kit["cases"]) != {"XPR-LAB-TASK-VOD", "XPR-LAB-TASK-SRT"}
            or component_kit["delivery"] != "delivered_readback_verified"):
        raise ValueError("Roku component kit does not establish native execution")
    path = "Library:" + component_kit["library_file_id"]
    sheets["Evidence Register"]["rows"].extend([
        [C06, component_kit["name"], path, component_kit["sha256"], component_kit["bytes"],
         "XPR-COORD-01", revision, "available", "custody_verified", "prepared_native_not_run", CONTROL],
        [C06, "VOD and SRT HTTP loopback", local["path"], local["sha256"], local["bytes"],
         "XPR-COORD-01", revision, "available", "verified_local_scope", "http_loopback_integration", CONTROL],
    ])
    sheets["Traceability Matrix"]["rows"].extend([
        [path, "EVIDENCES", C06, "prepared_native_not_run", CONTROL],
        [local["path"], "EXERCISES_SCOPE", C06, "http_loopback_integration", CONTROL],
    ])
    sheets["Directed Results"]["rows"].append([
        "VOD and SRT HTTP loopback", "ranges_and_srt_cues", "characterization", "PASS",
        "http_loopback_integration", "directed_nonadditive", revision, local["path"], local["sha256"],
        "Five HTTP controls; PTS duration and two cues", "Five controls; 71 s and LAB UNO/LAB DOS",
        C06, CONTROL, "NOT_RUN", "excluded",
    ])
    summary["hybrid_readiness"]["local_http_integrations"] += 1
    summary["hybrid_readiness"]["kits"]["roku_component_lan"] = {
        "prepared": 2, "executed": 0, "archive": component_kit["name"],
    }
    summary["audit_populations"]["directed_phase_records"] += 1

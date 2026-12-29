"""Proyecta los controles Portal migrados sin duplicar campañas."""

from pathlib import Path
import json

import project_management_reconciliation as audit

CONTROL = (".agents/workspace/product-characterization/runs/"
           "coord-portal-continuation/receipt.json")
C06 = "XPR-TSK-ASIS-C06-01"
C02 = "XPR-PBI-ASIS-C02"
LOCAL = "portal_permanent_control"
D05_RETURN = "doc/project-management/planning/quality/d05-native-reported-review.json"
HISTORIC_RUNNERS = "8f440de92ddc04540d2ea39280980178bc1acc2f"
D05_OBLIGATION = "XPR-COORD-OBL-D05"
D05_ADJUDICATION = str(Path(CONTROL).with_name("d05-native-adjudication.json"))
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


def checked(root, ref, revision=None):
    """Comprueba que la evidencia corresponda al recibo."""
    if revision is None:
        raw = (root / ref["path"]).read_bytes()
    else:
        audit.git(root, "merge-base", "--is-ancestor", revision, "HEAD")
        raw = audit.git(root, "show", f"{revision}:{ref['path']}")
    if (len(raw), audit.digest(raw)) != (ref["bytes"], ref["sha256"]):
        raise ValueError("Changed Portal continuation evidence")
    return raw


def verify_archived_fixtures(root, fixtures):
    """Lee las entradas exactas del ejecutor histórico, no sus sucesoras."""
    if set(fixtures) != set(CASES):
        raise ValueError("Missing permanent Portal fixture")
    for ref in fixtures.values():
        checked(root, ref, HISTORIC_RUNNERS)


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
    checked(root, receipt["runner"], HISTORIC_RUNNERS)
    verify_archived_fixtures(root, receipt["fixtures"])
    for ref in [receipt["historical_red"], *receipt["repeated_integrations"]]:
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
                 "D05: denegación nativa verificada, restauración no acreditada y corte no ejecutado. Roku diagnóstico pendiente. "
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
    record_stale_guard(root, sheets, summary, receipt, revision)
    record_d05_return(root, sheets, summary)
    record_d05_successor(root, sheets, summary, receipt["d05_successor"])


def record_stale_guard(root, sheets, summary, receipt, revision):
    """Incorpora la entrada previa a renovar, separada del callback posterior."""
    record = receipt["session_stale_guard"]
    source = record["source"]
    original = audit.git(root, "show", f"{revision}:{source['path']}")
    if len(original) != source["bytes"] or audit.digest(original) != source["sha256"]:
        raise ValueError("Stale-session historical source differs")
    checked(root, record["runner"], HISTORIC_RUNNERS)
    checked(root, record["fixture"], HISTORIC_RUNNERS)
    log = record["log"]
    lines = checked(root, log).decode().splitlines()
    rows = [json.loads(line[5:]) for line in lines if line.startswith("PASS ")]
    if (record["historical_reference"] != "E15" or record["credential_or_ota_execution"]
            or len(rows) != record["observations"] or len(rows) != 10 or lines[-1] != "FAILURES= 0"
            or len(lines) != 11 or len({r["label"] for r in rows}) != 10
            or any(r["actual"] != r["expected"] for r in rows)):
        raise ValueError("Incomplete stale-session evidence")
    for line, row in enumerate(rows, 1):
        sheets["Directed Results"]["rows"].append([
            "Stale session single-flight", row["label"], "characterization", "PASS", LOCAL,
            "directed_nonadditive", revision, f"{log['path']}:{line}", log["sha256"],
            str(row["expected"]), str(row["actual"]), C06, CONTROL, "NOT_RUN", "excluded",
        ])
    sheets["Evidence Register"]["rows"].append([
        C06, "Stale session single-flight", log["path"], log["sha256"], log["bytes"],
        "XPR-COORD-01", revision, "available", "verified_local_scope", LOCAL, CONTROL,
    ])
    sheets["Traceability Matrix"]["rows"].append([
        log["path"], "EXERCISES_SCOPE", C06, LOCAL, CONTROL,
    ])
    summary["portal_continuation"]["permanent_pass"] += len(rows)
    summary["audit_populations"]["directed_phase_records"] += len(rows)
    host = receipt["roku_host_acceptance"]
    if (host["authority"] != "Dirección" or host["platform"] != "Windows" or host["python"] != "3.14.3"
            or host["adjudication"] != "accepted_server_compatibility" or host["reported_pass"] != 8
            or host["roku_physical"] != "NOT_RUN"):
        raise ValueError("Host compatibility does not qualify native Roku")
    summary["hybrid_readiness"]["kits"]["roku_lan"]["host_compatibility"] = host



def record_d05_return(root, sheets, summary):
    """Separa el reporte del operador de la calificación de sus originales."""
    report = audit.read(root, D05_RETURN)
    if (report["authority"] != "Dirección" or not report["source_message"].startswith("Sentinel_")
            or report["archive_received"] or report["independent_acceptance"]
            or report["archive"] != "d05-native-results.zip" or report["new_run_authorized"]
            or report["platform"] != "Windows" or report["execution"] != "reported_executed"
            or report["reported_case_count"] != 2 or report["reported_outcome"] != "REVIEW"):
        raise ValueError("Unexpected D05 operator report")
    revision = report["published_base"]
    audit.git(root, "merge-base", "--is-ancestor", revision, "HEAD")
    tracker = summary["hybrid_readiness"]["kits"]["windows_d05"]
    tracker.update({"runner_execution_reported": True, "reported_review": 2, "adjudicated": 2})
    summary["hybrid_readiness"]["kits_not_run"] = 2
    d05 = next(row for row in sheets["Action Register"]["rows"] if row[0] == D05_OBLIGATION)
    d05[7] = ("Win32 5 y archivo preservado. El arnés se detuvo al verificar la ACL del "
              "directorio; corte abrupto NOT_RUN. Determinar la diferencia de DACL antes de repetir.")
    d05[8] += " | " + D05_RETURN + " | " + D05_ADJUDICATION
    archive = next(row for row in sheets["Evidence Register"]["rows"]
                   if row[9] == "prepared_native_not_run" and row[1] == tracker["archive"])
    archive[9] = "prepared_native_run_reported"
    for row in sheets["Traceability Matrix"]["rows"]:
        if row[0] == archive[2] and row[1] == "EVIDENCES":
            row[3] = "prepared_native_run_reported"
    raw = (root / D05_RETURN).read_bytes()
    sheets["Evidence Register"]["rows"].append([
        D05_OBLIGATION, "Windows D05 operator report (not original archive)",
        D05_RETURN, audit.digest(raw), len(raw), report["authority"], revision,
        "available", "reported_pending_adjudication", "native_operator_report", D05_RETURN,
    ])
    sheets["Traceability Matrix"]["rows"].append([
        D05_RETURN, "EVIDENCES", D05_OBLIGATION, "native_operator_report", D05_RETURN,
    ])

    native = audit.read(root, D05_ADJUDICATION)
    result = native["adjudication"]
    run = native["run"]
    observations = native["recorded_observations"]
    if (run["archive_sha256"] != archive[3] or run["exit_code"] != 1 or run["timed_out"]
            or native["originals"]["stdout.log"] != run["stdout_sha256"]
            or native["originals"]["stderr.log"] != run["stderr_sha256"]
            or [(r["id"], r["observed"]) for r in run["results"]] !=
            [("acl_denial", "REVIEW"), ("abrupt_child_reopen", "REVIEW")]
            or [r["stage"] for r in observations] != ["environment", "denied_reopen"]
            or observations[0]["filesystem"] != "NTFS" or observations[1]["win32_code"] != 5
            or not observations[1]["identity_preserved"]
            or observations[1]["owned_sha256_before"] != observations[1]["owned_sha256_while_denied"]
            or observations[1]["pending_entries"] != 1 or observations[1]["journal_entries"] != 1
            or result["abrupt_child_reopen"] != "NOT_RUN"
            or result["acl_denial"] != "native_denial_observed_recovery_not_verified"
            or result["obligation_closed"] or result["repeat_authorized"]):
        raise ValueError("D05 native partial evidence or disposition changed")
    native_path = "Library:" + native["original_library"]
    sheets["Evidence Register"]["rows"].append([
        D05_OBLIGATION, "D05 native results originals", native_path, native["original_sha256"],
        native["original_bytes"], "Dirección", run["product_fixture_revision"], "available",
        "originals_checked_partial_scope", "native_partial_evidence", D05_ADJUDICATION,
    ])
    sheets["Traceability Matrix"]["rows"].append([
        native_path, "EVIDENCES", D05_OBLIGATION, "native_partial_evidence", D05_ADJUDICATION,
    ])
    tracker["case_disposition"] = {key: result[key] for key in ("acl_denial", "abrupt_child_reopen")}


def record_d05_successor(root, sheets, summary, kit):
    """Mantiene el expediente anterior y la preparación sucesora en poblaciones distintas."""
    checked(root, kit["build_proof"])
    revision = kit["commit"]
    audit.git(root, "merge-base", "--is-ancestor", revision, "HEAD")
    if (kit["status"] != "COMPILED_NOT_RUN" or kit["delivery"] != "verified_readback"
            or kit["cases"] != ["acl_denial", "abrupt_child_reopen"]):
        raise ValueError("An unrun D05 successor is preparation only")
    path = "Library:" + kit["library_file_id"]
    sheets["Evidence Register"]["rows"].append([
        D05_OBLIGATION, kit["name"], path, kit["sha256"], kit["bytes"], "XPR-COORD-01",
        revision, "available", "custody_verified", "prepared_native_not_run", CONTROL,
    ])
    sheets["Traceability Matrix"]["rows"].append([
        path, "EVIDENCES", D05_OBLIGATION, "prepared_native_not_run", CONTROL,
    ])
    tracker = summary["hybrid_readiness"]
    tracker["kits_not_run"] += 1
    tracker["kits"]["windows_d05_successor"] = {
        "prepared": 2, "executed": 0, "archive": kit["name"],
    }
    action = next(row for row in sheets["Action Register"]["rows"] if row[0] == D05_OBLIGATION)
    action[7] = ("Sucesor reproducible entregado, ejecución pendiente. Iniciar corte en un proceso "
                 "independiente; cotejar DACL binaria y flags en el caso ACL. No repetir 0007.")
    action[8] += " | " + CONTROL

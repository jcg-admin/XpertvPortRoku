"""Proyecta la nueva autoridad de Dirección sin convertir dobles en aceptación."""

import json
from pathlib import Path
import re

import project_management_reconciliation as audit

SOURCE = "doc/project-management/planning/requirements/roku-operational-autonomy.json"
CONTROL = ".agents/workspace/product-characterization/runs/coord-autonomy-network/scope.json"
KEY = "XPR-REQ-TOBE-ROKU-AUTONOMY"
CRITERIA = (
    "without_computer", "no_bridge", "network_and_address_change",
    "connectivity_recovery", "incompatible_content",
)
STARTUP = {
    "account-init", "account-ota-boundary", "account-home", "account-home-once",
    "no-account-init", "no-account-registration-boundary", "no-account-ota-boundary", "no-account-waits",
}
PROFILE = "network_autonomy_local_scope"


def read_authority(root, existing):
    """No reutiliza identidades históricas ni extiende la aceptación."""
    r = audit.read(root, SOURCE)
    if (r["id"] != KEY or KEY in existing or r["authority"]["role"] != "Dirección"
            or r["authority"]["message"] != "Sentinel_925b30c8178c8191b8369bce12debb90"
            or r["qualification"] != "pending" or r["acceptance"] != "not_granted"
            or r["native"] != "NOT_RUN" or not r["identity_reconciliation"]["preserve_historical"]
            or tuple(c["key"] for c in r["criteria"]) != CRITERIA
            or any(c["native"] != "NOT_RUN" or not c["expected"] for c in r["criteria"])):
        raise ValueError("Invalid network autonomy authority or duplicate ID")
    audit.git(root, "merge-base", "--is-ancestor", r["identity_reconciliation"]["baseline"], "HEAD")
    return r


def checked(root, entry, revision=None):
    """Rechaza evidencia de un archivo que no sea el observado."""
    raw = ((root / entry["path"]).read_bytes() if revision is None
           else audit.git(root, "show", f"{revision}:{entry['path']}"))
    if len(raw) != entry["bytes"] or audit.digest(raw) != entry["sha256"]:
        raise ValueError("Network autonomy evidence changed")
    return raw.decode()


def check_probe_sources(root, scope):
    """Comprueba los archivos del arnés citado en la observación."""
    runner_revision = "8f440de92ddc04540d2ea39280980178bc1acc2f"
    audit.git(root, "merge-base", "--is-ancestor", runner_revision, "HEAD")
    for key in ("startup_runner", "renewal_runner"):
        checked(root, scope[key], runner_revision)
    for key in ("startup_fixture", "renewal_fixture"):
        checked(root, scope[key])


def observed_rows(text, count):
    """Confirma etiquetas únicas y observables; las líneas restantes son diagnóstico."""
    rows = [(i, json.loads(line[5:])) for i, line in enumerate(text.splitlines(), 1)
            if line.startswith("PASS {")]
    if (len(rows) != count or len({r["label"] for _, r in rows}) != count
            or any(r["actual"] != r["expected"] for _, r in rows)
            or text.splitlines()[-1] != "FAILURES= 0" or re.search(r"^FAIL ", text, re.M)):
        raise ValueError("Incomplete directed network autonomy results")
    return rows


def apply(root: Path, sheets, summary):
    """Registra un requisito, criterios observables y pruebas locales no aditivas."""
    high = sheets["High Level Requirements"]
    existing = {row[0] for name in ("Candidate Catalog", "Functional Requirements",
                                    "Non Functional Requirements", "High Level Requirements")
                for row in sheets[name]["rows"]}
    requirement = read_authority(root, existing)
    high["rows"].append([KEY, requirement["statement"], requirement["classification"], SOURCE])
    for key in ("note", "notes", "description"):
        if key in high:
            high[key] = "Requisito TO-BE autorizado; aceptación de producto pendiente."

    scope = audit.read(root, CONTROL)
    revision = scope["current_revision"]
    audit.git(root, "merge-base", "--is-ancestor", revision, "HEAD")
    if scope["network_used"] or scope["new_campaign_cases"] or scope["native_status"] != "NOT_RUN":
        raise ValueError("Autonomy was not exercised on native networking")
    check_probe_sources(root, scope)
    startup = checked(root, scope["startup"])
    startup_rows = [(i, re.fullmatch(r"PASS\s+([\w-]+)", line))
                    for i, line in enumerate(startup.splitlines(), 1) if line.startswith("PASS ")]
    diagnostic = "BRIGHTSCRIPT: ERROR: roSGNode.ObserveField: no active host node: (internal):(-1)"
    if (len(startup_rows) != 8 or any(not match for _, match in startup_rows)
            or {match[1] for _, match in startup_rows} != STARTUP
            or checked(root, scope["startup_stderr"]).splitlines() != [diagnostic, diagnostic]
            or f"revision {revision}; no native SceneGraph/HTTP/OTA execution" not in startup):
        raise ValueError("Unverified isolated startup")
    ownership = observed_rows(checked(root, scope["renewal_ownership"]), 10)
    observed_rows(checked(root, scope["stale_recheck"]), 10)
    direct = observed_rows(checked(root, scope["direct_routing_recheck"]), 21)
    raw = {item["label"]: item["actual"] for _, item in direct}
    if raw.get("unsupported_bridge bridge") != 1 or raw.get("unsupported_no_bridge bridge") != 0:
        raise ValueError("Historical bridge path must not be represented as retired")

    task = requirement["execution_task"]
    pbi = requirement["related_pbi"]
    board = next(row for row in sheets["Task Board"]["rows"] if row[0] == task)
    board[22] = " | ".join(filter(None, [board[22], KEY]))
    sheets["Task Contract Links"]["rows"].append([KEY, task, pbi[-1], "authorized_tobe_scope", SOURCE])
    board[30] = " | ".join([board[30] or "", *[c["expected"] for c in requirement["criteria"]]]).strip(" |")
    board[20] = " | ".join(filter(None, [board[20], SOURCE, CONTROL]))
    board[19] = ("Ingeniería C06 activa. Aislar arranque sin egreso y verificar recuperación de red, "
                 "catálogo y reproducción sin Bridge. Autonomía no aceptada; conservar la ruta AS-IS.")
    backlog = sheets["Product Backlog"]
    for item in backlog["rows"]:
        if item[0] in pbi:
            item[backlog["headers"].index("Criteria")] += " | " + KEY + ": ver criterios y límites de C06."
            if item[0] == pbi[-1]:
                item[backlog["headers"].index("PBI outstanding condition")] = board[19]
    references = sheets["References"]["rows"]
    references.extend([["roku_autonomy_native_pending", c["key"] + " | " + c["expected"], SOURCE]
                       for c in requirement["criteria"]])
    sheets["Scope"]["rows"].append(["authorized_tobe_network_autonomy", requirement["test_boundary"], SOURCE])
    sheets["Operational RTM"]["rows"].append([
        KEY, requirement["classification"], requirement["goal"], requirement["capability"],
        " | ".join(requirement["use_cases"]), " | ".join(pbi), task, SOURCE,
        None, "Arranque aislado | propiedad de callbacks | ruta directa",
        " | ".join(scope[k]["path"] for k in ("startup", "renewal_ownership", "direct_routing_recheck")),
        "partial_local_not_run_native", "NOT_RUN Roku físico; no acredita autenticación real.",
        requirement["acceptance"],
    ])
    trace = sheets["Traceability Matrix"]["rows"]
    for source in [requirement["goal"], requirement["capability"], *requirement["use_cases"], *pbi, task]:
        trace.append([KEY, "TRACES_TO", source, "authorized_tobe_scope", SOURCE])
    raw_req = (root / SOURCE).read_bytes()
    sheets["Evidence Register"]["rows"].append([
        task, "Dirección: requisito autorizado de autonomía", SOURCE, audit.digest(raw_req),
        len(raw_req), "Dirección", requirement["identity_reconciliation"]["baseline"],
        "available", "indexed_bytes", "authority_not_test", SOURCE,
    ])
    trace.append([SOURCE, "EVIDENCES", task, "management_authority_not_test", SOURCE])
    for key in ("startup", "renewal_ownership", "direct_routing_recheck", "stale_recheck"):
        entry = scope[key]
        sheets["Evidence Register"]["rows"].append([
            task, key, entry["path"], entry["sha256"], entry["bytes"], "XPR-COORD-01",
            revision, "available", "verified_local_scope", PROFILE, CONTROL,
        ])
        trace.append([entry["path"], "EXERCISES_SCOPE", KEY, PROFILE, CONTROL])
    out = sheets["Directed Results"]["rows"]
    for group, records in [
        ("startup", [(line, {"label": m[1], "actual": "PASS", "expected": "PASS"}) for line, m in startup_rows]),
        ("renewal_ownership", ownership),
    ]:
        entry = scope[group]
        for line, row in records:
            out.append([group, row["label"], "characterization", "PASS", PROFILE, "directed_nonadditive",
                        revision, f"{entry['path']}:{line}", entry["sha256"], str(row["expected"]),
                        str(row["actual"]), KEY, CONTROL, "NOT_RUN", "excluded"])
    summary["audit_populations"]["directed_phase_records"] = len(out)
    summary["network_autonomy"] = {
        "new_authorized_requirements": 1, "criteria_native_pending": 5, "local_directed_pass": 18,
        "rerun_nonadditive_existing": 31, "native": "NOT_RUN", "accepted": False,
    }

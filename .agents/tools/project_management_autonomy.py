"""Proyecta evidencia acotada y la preparación de C04 sin conceder aceptación."""

import json

import project_management_reconciliation as audit

ROOT = ".agents/workspace/agent-engineering/runs/"
INTAKE = ROOT + "coord-c04-prerequisites/"
ROKU = ROOT + "coord-roku-autonomy/"
PREFIX = "XPR-TSK-ASIS-"
INITIAL = ".agents/workspace/product-characterization/runs/coord-roku-initial-routing/"


def initial_routing(root):
    """Coteja la selección inicial separada del agotamiento y de los resultados nativos."""
    run = audit.read(root, INITIAL + "result-scope.json")
    log = (root / INITIAL / "run.log").read_bytes()
    audit.git(root, "merge-base", "--is-ancestor", run["source_revision"], "HEAD")
    if (audit.digest(log) != run["log_sha256"] or run["native_playback"]
            or run["additive"] or not run["independent_replay_byte_equal"]):
        raise ValueError("Unverified initial routing provenance")
    fields = ("selected", "direct", "bridge")
    expected = {f"{case} {field}": value for case, values in run["fixtures"].items()
                for field, value in zip(fields, values, strict=True)}
    observed = [json.loads(line[5:]) for line in log.decode().splitlines() if line.startswith("PASS ")]
    if (len(run["fixtures"]) != 4 or len(observed) != run["assertions_pass"] or len(expected) != 12
            or set(expected) != {row["label"] for row in observed}
            or any(expected[row["label"]] != row["actual"] or row["actual"] != row["expected"]
                   for row in observed)
            or run["assertions_fail"] or log.splitlines()[-1] != b"FAILURES= 0"):
        raise ValueError("Incomplete initial routing oracle")
    return run



def apply(root, sheets, summary):
    """No promueve las pruebas dirigidas ni cierra criterios pendientes."""
    board = {r[0]: r for r in sheets["Task Board"]["rows"]}
    deps = sheets["Dependencies"]["rows"]
    c04 = PREFIX + "C04-01"
    packet = audit.read(root, INTAKE + "c04-views.json")
    gates = [r for r in deps if r[0] == c04 and r[2] == "required"]
    pending = [r[1] for r in gates if r[4] != "required_completion_verified"]
    if len(gates) != 15 or len(packet["views"]) != 9 or packet["task"] != c04:
        raise ValueError("Incomplete C04 view or dependency population")
    if pending == [packet["remaining_required"]] and board[c04][25] != "accepted":
        board[c04][19] = "Matriz de nueve vistas preparada, no iniciada; 14/15 prerrequisitos. Falta Q03-02."
        findings = audit.read(root, INTAKE + "q03-scope.json")
        for key in findings["tasks"]:
            if board[key][25] not in {"qualification", "accepted"}:
                board[key][19] = findings["next_action"] if key.endswith("-01") else findings["boundary"]
        for key in findings["tasks"]:
            sheets["Audit Findings"]["rows"].append([
                key, "Q03 targeted verification", "open", findings["next_action"],
                INTAKE + "q03-scope.json", findings["boundary"],
            ])
    c06_path = ROOT + "coord-c05-design/c06-intake.json"
    if (root / c06_path).is_file():
        c06 = audit.read(root, c06_path)
        key = PREFIX + "C06-01"
        controls = [r for r in deps if r[0] == key and r[2] == "required"]
        if (c06["task"] != key or sorted(r[1] for r in controls) != c06["required_predecessors"]
                or c06["expected_original_entries"] != 91 or c06["substitute_population_authorized"]):
            raise ValueError("Unexpected C06 authority or population")
        missing = [r[1] for r in controls if r[4] != "required_completion_verified"]
        if not c06["authoritative_inventory_located"] and board[key][25] == "blocked":
            board[key][19] = c06["residual"]
            sheets["Audit Findings"]["rows"].append([
                key, "Original transition inventory", "open", c06["residual"],
                c06_path, c06["next_action"],
            ])
        summary["c06_entry"] = {"mandatory_pending": missing,
                                "expected_original_entries": c06["expected_original_entries"],
                                "inventory_located": c06["authoritative_inventory_located"]}
    if (root / INITIAL / "result-scope.json").is_file():
        initial = initial_routing(root)
        path = INITIAL + "run.log"
        log = (root / path).read_bytes()
        sheets["Evidence Register"]["rows"].append([
            initial["task_context"], "Initial Roku route selection", path, audit.digest(log), len(log),
            "XPR-COORD-01", initial["source_revision"], "available", "indexed_bytes",
            "separate_isolated_route_selection", INITIAL + "result-scope.json",
        ])
        sheets["Traceability Matrix"]["rows"].append([
            path, "EVIDENCES", initial["task_context"], "separate_isolated_route_selection",
            INITIAL + "result-scope.json",
        ])
        summary["roku_initial_routing"] = {"fixtures": len(initial["fixtures"]), "pass": initial["assertions_pass"],
                                           "additive": False, "native": False}
    path = ROKU + "run.log"
    raw = (root / path).read_bytes()
    manifest = dict(reversed(line.split("  ", 1)) for line in
                    (root / ROKU / "SHA256SUMS").read_text().splitlines())
    rows = [json.loads(line[5:]) for line in raw.decode().splitlines()
            if line.startswith("PASS ")]
    if (audit.digest(raw) != manifest["run.log"] or len(rows) != 12
            or len({r["label"] for r in rows}) != 12
            or any(r["actual"] != r["expected"] for r in rows)
            or raw.splitlines()[-1] != b"FAILURES= 0"):
        raise ValueError("Unverified independent Roku autonomy replay")
    for key, filename, scope in [
        (c04, path, "isolated_routing_and_subtitle_replay"),
        (c04, INTAKE + "c04-views.json", "prepared_documentary_matrix"),
    ]:
        evidence = (root / filename).read_bytes()
        sheets["Evidence Register"]["rows"].append([
            key, "Roku autonomy scope", filename, audit.digest(evidence), len(evidence),
            "XPR-COORD-01", None, "available", "indexed_bytes", scope, filename,
        ])
        sheets["Traceability Matrix"]["rows"].append([filename, "EVIDENCES", key, scope, filename])
    summary["c04_preparation"] = {"gates": len(gates), "resolved": len(gates) - len(pending),
                                    "pending": pending, "roku_local_nonadditive_pass": len(rows)}

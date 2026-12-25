"""Proyecta decisiones nuevas sin reemplazar Execution State histórico."""

from collections import Counter
import re

import project_management_reconciliation as audit
import project_management_lifecycle as lifecycle
import project_management_documentary_gates as documentary

CONTROL = "doc/project-management/planning/quality/coordination-adjudication.json"
BOARD_SOURCE = "doc/project-management/planning/backlog/execution-register.json"


def measured_value(payload, expression):
    """Lee una observación literal o una cardinalidad de una colección conservada."""
    path, _, operation = expression.partition("|")
    for key in path.split("/"):
        payload = payload[key]
    if operation == "count":
        if not isinstance(payload, (list, dict)):
            raise ValueError("Adjudication count requires a collection")
        return len(payload)
    if operation:
        raise ValueError("Unknown adjudication comparison")
    return payload


def apply(root, sheets, summary, original):
    """Exige autoridad, bytes de evidencia y criterio antes de cambiar una vista."""
    control = audit.read(root, CONTROL)
    tasks = audit.index_unique(original["tasks"])
    scoped = audit.read(root, lifecycle.CONTROL)
    reviews = audit.index_unique([*control["reviews"], *scoped["reviews"]], "task")
    reproduced = documentary.generate(root)
    board = {row[0]: row for row in sheets["Task Board"]["rows"]}
    execution = {row[0]: row for row in sheets["Execution Register"]["rows"]}
    ledger = {row[0]: row for row in sheets["Operational RTM"]["rows"]}
    counts = Counter()
    custody = control["laboratory_evidence"]
    lab_path = root / custody["path"]
    if audit.digest(lab_path.read_bytes()) != custody["sha256"]:
        raise ValueError("Laboratory evidence changed")
    observed = audit.read(root, custody["path"])["tasks"]
    if {row["task"] for row in control["directed"]} != set(observed):
        raise ValueError("Incomplete directed adjudication")
    for key, spec in reviews.items():
        task = tasks[key]
        r = board[key]
        if task["observed_status"] != "awaiting_review":
            raise ValueError(f"Adjudication does not match historical state: {key}")
        refs = {item["path"]: item for item in task["state_evidence"]["evidence"]}
        proof = spec["proof"]
        expected = refs[proof["path"]]["sha256"]
        payload = (root / proof["path"]).read_bytes()
        if audit.digest(payload) != expected:
            raise ValueError(f"Task proof changed: {key}")
        if proof["format"] == "json":
            data = audit.read(root, proof["path"])
            matches = bool(proof["checks"]) and all(
                measured_value(data, field) == wanted for field, wanted in proof["checks"].items()
            )
        else:
            matches = bool(proof["anchor"]) and proof["anchor"].casefold() in payload.decode().casefold()
        if not matches:
            raise ValueError(f"Task evidence does not support its decision: {key}")
        if task["dependencies"] and spec["disposition"] != "dependency_pending":
            raise ValueError(f"Required task dependency cannot be assumed: {key}")
        r[14], r[19] = spec["disposition"], spec["next_action"]
        r[24] = "residuals_pending"
        if spec["disposition"] in lifecycle.STAGES:
            implemented = [entry["criterion"] for entry in spec.get("criteria", [])]
            if implemented != task["acceptance"]:
                raise ValueError(f"Incomplete task criteria: {key}")
            if reproduced[key]["path"] != proof["path"]:
                raise ValueError(f"Lifecycle adjudication does not reference replay: {key}")
            for gate in spec["gates"].values():
                path, _, reference = gate["locator"].partition("#")
                if reference != key or audit.read(root, path)[key] != reproduced[key]:
                    raise ValueError(f"Unreproduced lifecycle control: {key}")
            r[23] = "entry_verified_for_documentary_review"
            r[24] = "criterion_met_for_documentary_scope"
            r[15] = " | ".join(
                f"{entry['criterion']} → {entry['observation']}" for entry in spec["criteria"]
            )
        execution[key][13] = spec["finding"]
        sheets["Audit Findings"]["rows"].append([
            key, "Independent historical review", spec["disposition"], spec["finding"],
            proof["path"], spec["next_action"],
        ])
        counts[spec["disposition"]] += 1
    for spec in control["directed"]:
        key = spec["task"]
        r = board[key]
        if observed[key].get("consumer_executed", observed[key].get("consumers_executed")) is not False:
            raise ValueError(f"Directed work exceeded the consumer execution boundary: {key}")
        if not spec["checks"] or any(measured_value(observed[key], name) != value
                                     for name, value in spec["checks"].items()):
            raise ValueError(f"Directed observation does not support its decision: {key}")
        if not spec["limitation"] or tasks[key]["acceptance_granted"]:
            raise ValueError(f"Unexpected directed qualification or missing residual: {key}")
        r[14], r[19] = spec["disposition"], spec["limitation"]
        r[23], r[24] = spec["entry"], "residuals_pending"
        execution[key][13] = spec["observed"]
        sheets["Evidence Register"]["rows"].append([
            key, "laboratory evidence", custody["path"], custody["sha256"], lab_path.stat().st_size,
            "XPR-COORD-01", control["base"], "available", "indexed_bytes", "bounded_lab", CONTROL,
        ])
        sheets["Traceability Matrix"]["rows"].append([
            custody["path"], "EVIDENCES", key, "bounded_lab", CONTROL,
        ])
    capabilities = {row[0]: row[2] for row in sheets["Capabilities"]["rows"]}
    requirements = {row[0]: row[1] for row in sheets["Candidate Catalog"]["rows"]}
    for row in control["rtm_context"]:
        req, cap, doc = (row[key] for key in ("requirement", "capability", "shared_document"))
        if not (root / f"doc{doc}.rst").is_file():
            raise ValueError("Missing shared document")
        def cites(value):
            return doc in re.findall(r":doc:`(/[^ `]+)`", value)
        if not cites(capabilities[cap]) or not cites(requirements[req]):
            raise ValueError(f"Missing documentary context for {req} and {cap}")
        ledger[req][3] = cap
        ledger[req][12] += " Capacidad en contexto documental; no acredita realización."
    summary["coordination_adjudication"] = {
        "reviewed_historical_tasks": len(reviews), "dispositions": dict(counts),
        "original_review_queue": sum(t["observed_status"] == "awaiting_review" for t in tasks.values()),
        "directed_tasks": len(observed), "rtm_documentary_links": len(control["rtm_context"]),
        "product_acceptances": 0,
    }

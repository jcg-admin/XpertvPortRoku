"""Proyecta decisiones nuevas sin reemplazar Execution State histórico."""

from collections import Counter
import re

import project_management_reconciliation as audit
import project_management_lifecycle as lifecycle
import project_management_documentary_gates as documentary
import project_management_completion_receipts as completion_receipts
import project_management_coordination_dossiers as coordination_dossiers
import project_management_quality_cut as quality_cut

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


def verify_scoped_receipt(root, key, task, spec, documented):
    """Verifica comprobantes independientes sin transferir alcance al producto."""
    source = spec["review_receipt"]
    path = source["path"]
    if audit.digest((root / path).read_bytes()) != source["sha256"]:
        raise ValueError(f"Scoped evidence digest differs: {key}")
    receipt = audit.read(root, path)
    if source.get("kind"):
        if any(g["locator"] != f"{path}#/tasks/{key}" for g in spec["gates"].values()):
            raise ValueError(f"Unexpected completion authority: {key}")
        if (spec["disposition"] == "acceptance_granted"
                and spec["acceptance_authority"]["locator"] not in {f"{table}#/reviews/{key}" for table in (lifecycle.ACCEPTANCE, lifecycle.CUSTODY_ACCEPTANCE)}):
            raise ValueError(f"No explicit completion authority: {key}")
        completion_receipts.verify(root, task, spec, receipt)
        return path
    item = receipt["tasks"][key]
    for gate in spec["gates"].values():
        if gate["locator"] != f"{path}#/tasks/{key}":
            raise ValueError(f"Unexpected scoped gate authority: {key}")
    if spec["disposition"] == "acceptance_granted":
        if (spec["scope"] != "documentary_deliverable" or key not in documented
                or documented[key]["path"] != spec["proof"]["path"]
                or item["original_criteria"] != task["acceptance"]
                or item["verdict"] != "eligible_for_bounded_documentary_acceptance"
                or item["native_execution"] or item["promotion"]
                or item["historical_status"] != "awaiting_review"
                or spec["acceptance_authority"]["locator"] != f"{lifecycle.FOLLOWUP}#/reviews/{key}"):
            raise ValueError(f"No independently verified documentary completion: {key}")
        for evidence, digest in item["required_evidence_sha256"].items():
            if audit.digest(audit.git(root, "show", f"{receipt['source_commit']}:{evidence}")) != digest:
                raise ValueError(f"Documentary acceptance input differs: {key}")
    elif (spec["scope"] != "isolated_lab" or not item["exact_case_rows_match"]
          or item["scope"] != "MODEL_ORACLE_ONLY"
          or item["counts"] != {"PASS_MODEL": 5, "NEGATIVE_REJECTED": 2}
          or any(r["observed"] == r["expected"] or r["corrected_projection"] != r["expected"]
                 for r in item["negative_controls"].values())):
        raise ValueError(f"Isolated model receipts do not support qualification: {key}")
    return path


def apply(root, sheets, summary, original):
    """Exige autoridad, bytes de evidencia y criterio antes de cambiar una vista."""
    control = audit.read(root, CONTROL)
    tasks = audit.index_unique(original["tasks"])
    scoped = lifecycle.active_reviews(root, audit)
    reviews = audit.index_unique(control["reviews"], "task")
    reviews.update(scoped)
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
        proof = spec["proof"]
        supplemental = (key in coordination_dossiers.PARTIAL_TASKS
                        and task["observed_status"] == "partial_execution"
                        and spec.get("review_receipt", {}).get("kind") == coordination_dossiers.KIND)
        supplemental |= ((key, task["observed_status"]) in {
                         (quality_cut.PREFIX + "C04-01", "preparation_only"),
                         (quality_cut.PREFIX + "C05-01", "blocked_by_dependencies"),
                         }
                         and spec.get("review_receipt", {}).get("kind") == quality_cut.KIND)
        if supplemental:
            # Estas tareas estaban parcialmente ejecutadas, sin recepción histórica.
            # El alcance y los inputs se comprueban abajo mediante el recibo fijado.
            matches = proof["path"] == spec["review_receipt"]["path"]
        else:
            if task["observed_status"] != "awaiting_review":
                raise ValueError(f"Adjudication does not match historical state: {key}")
            refs = {item["path"]: item for item in task["state_evidence"]["evidence"]}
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
            path = "doc/project-management/planning/quality/confirmed-completion-dependencies.json"
            records = audit.read(root, path)["edges"]
            proven = {r["prerequisite"] for r in records if r["task"] == key
                      and scoped.get(r["prerequisite"], {}).get("disposition") == "acceptance_granted"
                      and scoped[r["prerequisite"]]["scope"] == "documentary_deliverable"}
            if set(task["dependencies"]) != proven or not spec.get("dependency_resolved"):
                raise ValueError(f"Required task dependency cannot be assumed: {key}")
        r[14], r[19] = spec["disposition"], spec["next_action"]
        r[24] = "residuals_pending"
        if spec["disposition"] in lifecycle.STAGES:
            implemented = [entry["criterion"] for entry in spec.get("criteria", [])]
            if implemented != task["acceptance"]:
                raise ValueError(f"Incomplete task criteria: {key}")
            if spec.get("review_receipt"):
                verify_scoped_receipt(root, key, task, spec, reproduced)
            else:
                if reproduced[key]["path"] != proof["path"]:
                    raise ValueError(f"Lifecycle adjudication does not reference replay: {key}")
                for gate in spec["gates"].values():
                    path, _, reference = gate["locator"].partition("#")
                    if reference != key or audit.read(root, path)[key] != reproduced[key]:
                        raise ValueError(f"Unreproduced lifecycle control: {key}")
            r[23] = "entry_verified_for_scoped_review"
            r[24] = (f"accepted_{spec['scope']}" if spec["disposition"] == "acceptance_granted"
                     else "criterion_met_for_scoped_qualification")
            r[15] = " | ".join(
                f"{entry['criterion']} → {entry['observation']}" for entry in spec["criteria"]
            )
        if spec.get("review_receipt"):
            authority = spec["review_receipt"]["path"]
            payload = (root / authority).read_bytes()
            sheets["Evidence Register"]["rows"].append([
                key, "Independent scoped adjudication", authority, audit.digest(payload),
                len(payload), "XPR-COORD-01", None, "available", "verified_scoped_receipt",
                spec["scope"], lifecycle.FOLLOWUP,
            ])
            sheets["Traceability Matrix"]["rows"].append([
                authority, "EVIDENCES", key, spec["scope"], lifecycle.FOLLOWUP,
            ])
        execution[key][13] = spec["finding"]
        sheets["Audit Findings"]["rows"].append([
            key, "Independent historical review", spec["disposition"], spec["finding"],
            proof["path"], spec["next_action"],
        ])
        counts[spec["disposition"]] += 1
    pending = "XPR-TSK-ASIS-D01-03"
    if (any(spec.get("review_receipt") for spec in scoped.values())
            and scoped.get(pending, {}).get("disposition") != "acceptance_granted"):
        source = (".agents/workspace/agent-engineering/runs/coord-post-milestone/"
                  "documentary-acceptance-qa.json")
        item = audit.read(root, source)["tasks"][pending]
        if item["verdict"] != "qualification_open" or not item["unresolved_exact_bytes"]:
            raise ValueError("D01 qualification residual not adjudicated")
        observation = ("Faltan el arnés exacto de Bridge 0600000b y la preimagen de Installer; "
                       "la búsqueda Git no encontró sus SHA. No ejecutar ni sustituir por una variante.")
        board[pending][19] = observation
        board[pending][24] = "documentary_provenance_pending"
        execution[pending][13] += " " + observation
        sheets["Audit Findings"]["rows"].append([
            pending, "Documentary provenance gap", "open", observation,
            source, "Verificar el material de custodia con acceso específico; no es un bloqueo Windows.",
        ])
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
        "documentary_acceptances": sum(s["disposition"] == "acceptance_granted"
                                       and s["scope"] == "documentary_deliverable" for s in scoped.values()),
        "isolated_model_acceptances": sum(s["disposition"] == "acceptance_granted"
                                           and s["scope"] == "isolated_lab" for s in scoped.values()),
    }

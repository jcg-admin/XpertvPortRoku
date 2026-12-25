"""Separa línea base, transiciones vigentes y verificación técnica."""

from collections import Counter, defaultdict
import json

import project_management_reconciliation as audit
import project_management_characterizations as characterizations
import project_management_lifecycle as lifecycle
import project_management_nonadditive as nonadditive
import project_management_completion as completion
import project_management_direction as direction

LEDGER = "doc/project-management/planning/quality/operational-transition-ledger.json"
DECISIONS = "doc/project-management/planning/quality/coordination-adjudication.json"
MANIFEST = "doc/project-management/planning/quality/execution-populations.json"
REGISTER = "doc/project-management/planning/backlog/execution-register.json"


def replay(baseline, events, justified, required=None):
    """Aplica transiciones cronológicas sin inventar altas ni adjudicaciones."""
    states = dict(baseline)
    required = required or {}
    rows = []
    seen = set()
    for ordinal, event in enumerate(events, 1):
        key = event["task"]
        if (event["sequence"] != ordinal or key not in states or states[key] != event["from"]
                or event["from"] == event["to"] or (event["increment"], key) in seen
                or ((ordinal, key) not in justified and key not in justified)):
            raise ValueError(f"Invalid operational transition: {key}")
        proposal = justified.get((ordinal, key), justified.get(key))
        destinations = {
            "reviewed_with_residuals": "reviewed_residuals",
            "dependency_pending": "blocked_dependency",
            "lab_verified_dependency_pending": "lab_work_verified",
            "lab_composed_with_residual": "lab_work_verified",
            "lab_proposal_with_residual": "lab_work_verified",
            "documentary_verified_execution_reserved": "documentary_qualification",
        }
        code = proposal.get("disposition") if isinstance(proposal, dict) else proposal
        destination = (lifecycle.assess_transition(key, states[key], code, proposal)
                       if code in lifecycle.STAGES and isinstance(proposal, dict)
                       else destinations.get(code))
        if code in lifecycle.STAGES and code != "work_reopened" and any(
                states.get(predecessor) != "accepted" for predecessor in required.get(key, ())):
            raise ValueError(f"Required predecessor was not yet accepted for transition: {key}")
        if destination is None or event["decision"] != code or event["to"] != destination:
            raise ValueError(f"Unsupported operational state: {key}")
        seen.add((event["increment"], key))
        states[key] = event["to"]
        rows.append([ordinal, event["increment"], key, event["from"], event["to"],
                     event["decision"], event.get("decision_source", DECISIONS), LEDGER,
                     event.get("decision_revision"), event.get("decision_sha256")])
    return states, rows


def roles(sheets):
    """Clasifica el alcance de casos actuales sin confundirlo con REQ."""
    rows = sheets["Test Cases"]["rows"]
    sheets["Test Cases"]["headers"].extend(["Evidence role", "Role authority"])
    before = Counter(r[13] for r in rows if r[11] == "not_adjudicated")
    for r in rows:
        if r[10]:
            role, source = "individual_requirement_verification", r[6]
        elif r[11] in ("obligation_only", "obligation_or_task_only"):
            role, source = "technical_responsibility", r[5]
        elif r[13] == "current" and r[11] == "not_adjudicated":
            if r[1] == "Desktop portable vigente" and r[2].startswith("Harness "):
                role, source = "infrastructure", "tests/desktop/HarnessCharacterization.cs"
            else:
                role, source = "campaign_context", MANIFEST
            r[11] = role + "_without_requirement_claim"
        elif r[11] == "context_only":
            role, source = "campaign_context", r[6]
        else:
            role, source = "pending_disposition", None
        r.extend([role, source])
    after = Counter(r[13] for r in rows if r[11] == "not_adjudicated")
    return {
        "undisposed_before": dict(before), "undisposed_after": dict(after),
        "current_role_counts": dict(Counter(r[17] for r in rows if r[13] == "current")),
        "without_individual_requirement": sum(not r[10] for r in rows),
        "current_without_individual_requirement": sum(not r[10] for r in rows if r[13] == "current"),
    }


def dependencies(root, sheets, states, decisions):
    """Identifica el efecto de relaciones obligatorias sin satisfacerlas por evidencia parcial."""
    results = {}
    control = "doc/project-management/planning/quality/confirmed-completion-dependencies.json"
    approved = {}
    if (root / control).is_file():
        receipt = audit.read(root, control)
        if receipt["scope"] != "documentary_deliverable":
            raise ValueError("Unexpected dependency completion scope")
        for entry in receipt["edges"]:
            key = entry["task"], entry["prerequisite"]
            if (key in approved or not entry["criterion"] or entry["authority"] not in {lifecycle.ACCEPTANCE, lifecycle.CUSTODY_ACCEPTANCE}):
                raise ValueError(f"Invalid dependency completion: {key}")
            approved[key] = entry
    policy = direction.read_direction(root)
    excluded = tuple(policy["excluded_dependency"])
    affected = set()
    sheets["Dependencies"]["headers"].extend(
        ["Current prerequisite", "Effect on dependent", "Adjudication source"])
    for row in sheets["Dependencies"]["rows"]:
        task, prerequisite, kind = row[:3]
        if kind != "required":
            row.extend([states[prerequisite], "consultation_only", None])
            continue
        if task == prerequisite or (task, prerequisite) in results:
            raise ValueError("Invalid mandatory dependency population")
        previous = states[prerequisite]
        edge = (task, prerequisite)
        if edge in approved:
            decision = decisions.get(prerequisite, {})
            if (previous != "accepted" or decision.get("scope") != "documentary_deliverable"
                    or decision.get("disposition") != "acceptance_granted"):
                raise ValueError(f"Dependency cannot close without scoped completion: {edge}")
            results[edge] = "gate_met_documentary_scope"
            row[4] = "required_completion_verified"
            row.extend([previous, approved[edge]["criterion"], control])
            continue
        if edge == excluded:
            results[edge] = "historical_excluded_by_direction"
            row[4] = "required_excluded_by_direction"
            row.extend([previous, "Pendiente histórico; no bloquea la ingeniería local.", direction.SOURCE])
            continue
        effect = ("gate_not_met_residuals_open" if previous in ("reviewed_residuals",
                  "lab_work_verified", "documentary_qualification") else "gate_not_met_no_completion")
        results[(task, prerequisite)] = effect
        affected.add(task)
        row[4] = "required_completion_not_verified"
        row.extend([previous, "Blocks admission or closure, not independent read-only work.", LEDGER])
    if excluded in approved or excluded not in results or not set(approved) <= set(results):
        raise ValueError("Unknown resolved mandatory dependency")
    return {"mandatory_edges": len(results), "resolved_mandatory_edges": len(approved), "dependent_tasks_affected": len(affected),
            "mandatory_historical_excluded": 1, "mandatory_operational_open": len(results) - len(approved) - 1,
            "effects": dict(Counter(results.values())),
            "affected_tasks": sorted(affected)}


def backlog(root, sheets):
    """Concilia PBI, tareas y obligaciones por claves oficiales, no por títulos."""
    task_index = defaultdict(list)
    for row in sheets["Task Board"]["rows"]:
        task_index[row[2]].append(row[0])
    obligation_index = defaultdict(list)
    for row in sheets["Action Register"]["rows"]:
        if row[0].startswith("XPR-COORD-OBL-"):
            for pbi in row[5].split(" | "):
                obligation_index[pbi].append(row[0])
    decompositions = {
        "XPR-PBI-ASIS-D05": "Separar retiro portable, persistencia NTFS y ciclo STA como criterios independientes.",
        "XPR-PBI-ASIS-D02": "Separar predicados del escritor, entrega por socket y causalidad del consumidor.",
        "XPR-PBI-ASIS-R02": "Separar respuesta/época, cierre dirigido y reproducción física.",
        "XPR-PBI-ASIS-Q01": "Separar recepción de perfiles, autorización de X02 y ejecución de consumidores.",
        "XPR-PBI-ASIS-Q02": "Separar recuperación de originales, resolución de localizadores y build reservado.",
    }
    sheets["Product Backlog"]["headers"].extend(["Tasks in execution register", "Task count",
        "Direct obligations", "Decomposition assessment"])
    refinements = audit.read(root, "doc/project-management/planning/backlog/coordination-backlog.json")
    refinement_index = {item["id"]: item["refinement"] for item in refinements["items"]}
    sheets["Product Backlog"]["headers"].extend(["Refinement deliverables", "Reassessment trigger"])
    unallocated = []
    for row in sheets["Product Backlog"]["rows"]:
        key, _, kind = row[:3]
        title = decompositions.get(key)
        if kind == "coordination_pbi" and not task_index[key]:
            title = "Refinar criterios y tareas antes de habilitar ejecución; no existe vínculo explícito al registro."
            unallocated.append(key)
        refined = refinement_index.get(key)
        if kind == "coordination_pbi" and (not refined or len(refined["deliverables"]) != 2
                                            or not refined["trigger"]):
            raise ValueError(f"Incomplete PBI refinement: {key}")
        row.extend([" | ".join(task_index[key]) or None, len(task_index[key]),
                    " | ".join(obligation_index[key]) or None, title,
                    " | ".join(refined["deliverables"]) if refined else decompositions.get(key),
                    refined["trigger"] if refined else None])
    return {"coordination_without_registered_tasks": unallocated,
            "product_pbi_requiring_additional_decomposition": sorted(decompositions),
            "tasks_linked_to_existing_pbi": sum(map(len, task_index.values()))}


def apply(root, sheets, summary, registry):
    """Registra la evolución sin cambiar la evidencia histórica ni aceptar por filtro."""
    control = audit.read(root, LEDGER)
    adjudication = audit.read(root, DECISIONS)
    base = control["baseline_revision"]
    raw = audit.git(root, "show", f"{base}:{REGISTER}")
    if audit.digest(raw) != control["baseline_register_sha256"] or raw != (root / REGISTER).read_bytes():
        raise ValueError("Historical baseline register changed")
    audit.git(root, "merge-base", "--is-ancestor", base, "HEAD")
    board = sheets["Task Board"]["rows"]
    baseline = {r[0]: r[5] for r in board}
    if set(baseline) != {t["id"] for t in registry["tasks"]} or len(board) != len(baseline):
        raise ValueError("Operational baseline does not cover all tasks")
    staged = lifecycle.active_reviews(root, audit)
    decisions = {r["task"]: r["disposition"] for r in
                 [*adjudication["reviews"], *adjudication["directed"], *staged.values()]}
    authorized = {}
    pinned = {}
    last_events = {}
    for event in control["events"]:
        revision = event["decision_revision"]
        digest = event["decision_sha256"]
        source = event.get("decision_source", DECISIONS)
        if source not in {DECISIONS, *lifecycle.SCOPED_SOURCES}:
            raise ValueError(f"Unknown decision source: {source}")
        cache_key = revision, digest, source
        if cache_key not in pinned:
            audit.git(root, "merge-base", "--is-ancestor", revision, "HEAD")
            raw = audit.git(root, "show", f"{revision}:{source}")
            if audit.digest(raw) != digest:
                raise ValueError(f"Decision object differs: {revision}")
            frozen = json.loads(raw)
            pinned[cache_key] = audit.index_unique([*frozen["reviews"], *frozen["directed"]], "task")
        task = event["task"]
        authorized[(event["sequence"], task)] = pinned[cache_key][task]
        last_events[task] = event["decision"]
    required = {task["id"]: task["dependencies"] for task in registry["tasks"]}
    states, transition_rows = replay(baseline, control["events"], authorized, required)
    if last_events != decisions:
        raise ValueError("Latest decisions and transitions do not reconcile")
    sheets["Task Board"]["headers"].append("Current operational state")
    for row in board:
        row.append(states[row[0]])
    sheets["State Transitions"] = {"headers": ["Sequence", "Increment", "Task", "From", "To",
        "Decision", "Evidence authority", "Transition authority", "Frozen decision revision",
        "Decision SHA-256"], "rows": transition_rows,
        "note": "Lectura secuencial desde el registro histórico congelado; no sustituye Execution State."}
    links = roles(sheets)
    links["bounded_characterizations"] = characterizations.apply(root, sheets)
    links["producer_overlap_review"] = nonadditive.apply(sheets)
    links["bridge_overlap_review"] = nonadditive.bridge_replays(root, sheets)
    links["historical_bridge_responsibility"] = completion.historical_bridge(root, sheets)
    test_rows = sheets["Test Cases"]["rows"]
    links["undisposed_after"] = dict(Counter(r[13] for r in test_rows if r[11] == "not_adjudicated"))
    links["without_individual_requirement"] = sum(not r[10] for r in test_rows)
    impacts = dependencies(root, sheets, states, staged)
    inventory = backlog(root, sheets)
    before, after = links["undisposed_before"], links["undisposed_after"]
    baseline_metrics = control["baseline_comparison"]
    if sum(before.values()) != baseline_metrics["test_records_undisposed"] or (
        before.get("current", 0) != baseline_metrics["current_undisposed"]
    ):
        raise ValueError("Historical comparison missing an adjudicated increment boundary")
    current_remaining = after.get("current", 0)
    for row in sheets["Audit Findings"]["rows"]:
        if row[0] == "TEST-LINKAGE":
            row[1] = "Test disposition and individual requirement gaps"
            row[2:] = ["open" if sum(after.values()) else "resolved",
                       f"{sum(after.values())} sin disposición (vigentes: {current_remaining}); "
                       f"{links['without_individual_requirement']} no enlazan un requisito individual.",
                       LEDGER, "Revisar históricos y superpuestos; contexto no es verificación de requisito."]
        elif row[0] in ("AUD-TRACE-01", "AUD-TEST-01"):
            row[3] += " Se separan cobertura individual, responsabilidad, contexto e infraestructura vigente."
    for row in sheets["Risks"]["rows"]:
        if row[0] == "xpr-rsk-0001-execution-tree-unavailability":
            row[2] = "partially_mitigated_with_residuals"
            row[4] += " | Referencias exactas recuperadas; W03 padre verificado, W01/W02 siguen parciales."
    sheets["Deliverables"]["rows"].append([LEDGER, "versioned_operational_transitions", base, LEDGER])
    summary["operational"] = {
        "states": dict(Counter(states.values())), "historical": dict(Counter(baseline.values())),
        "transitions": len(transition_rows), "links": links, "dependencies": impacts,
        "product": inventory, "document_paths_audited": len(sheets["Document Inventory"]["rows"]),
    }
    references = {"Desktop portable vigente": "Desktop portable vigente PASS",
                  "Roku local vigente": "Roku local vigente PASS"}
    baseline_run_matches = {"Desktop portable vigente": 78, "Roku local vigente": 362}
    active_runs = summary["execution_populations"]["current"]
    metrics = [
        ["Cola histórica en revisión", len(board), summary["operational"]["historical"].get("review", 0),
         summary["operational"]["states"].get("review", 0), LEDGER,
         "Misma población; cambia la disposición, no se acepta producto."],
        ["Registros sin disposición de trazabilidad", len(sheets["Test Cases"]["rows"]), sum(before.values()),
         sum(after.values()), LEDGER, "No equivale a ausencia de enlace individual a requisito."],
        ["Ejecución vigente sin disposición", sum(r[13] == "current" for r in sheets["Test Cases"]["rows"]),
         before.get("current", 0), current_remaining, MANIFEST, "Denominador actual fijo; roles separados."],
        ["Dependencias obligatorias con efecto adjudicado", impacts["mandatory_edges"],
         baseline_metrics["mandatory_effects_adjudicated"],
         impacts["mandatory_edges"], LEDGER, "Efecto determinado; no significa cumplimiento."],
    ]
    metrics.extend([
        [label, sum(active_runs[profile].values()), baseline_run_matches[profile],
         active_runs[profile].get("PASS", 0), MANIFEST, "Resultado técnico local, no aceptación nativa."]
        for profile, label in references.items()
    ])
    sheets["Increment Comparison"] = {"headers": ["Metric", "Denominator", "Baseline", "Current",
        "Source", "Boundary"], "rows": metrics,
        "note": "Contraste contra 0004; valores de pruebas y gestión no se suman."}

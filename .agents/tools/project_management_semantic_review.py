"""Adjudica fuentes documentales y preserva el alcance de las pruebas retenidas."""

from collections import Counter

from jsonschema import Draft202012Validator

import project_management_reconciliation as audit

REVIEW = "doc/project-management/planning/requirements/semantic-review.json"
SCHEMA = "doc/project-management/planning/schemas/requirements-semantic-review.schema.json"
PENDING = {
    "pending_semantic_review",
    "classified_pending_semantic_review",
    "pending_revision_reconciliation",
}


def review_queue(knowledge):
    """Deriva prioridades y responsables sin adjudicar la evidencia."""
    by_unit = audit.index_unique(
        [{"unit": row[0], "row": row} for row in knowledge], "unit")
    queue = []
    for key, unit in by_unit.items():
        row = unit["row"]
        source, family, status = row[2], row[10], row[11]
        if status not in PENDING:
            continue
        if family in {"engineering_control", "technical_dependency", "observed_constraints"}:
            priority, owner, reviewer = "P0", "Business Analyst", "Coordination"
        elif source.startswith(("doc/requirements/", "doc/business/", "doc/analysis/",
                                "doc/architecture/")):
            priority, owner, reviewer = "P1", "Business Analyst", "Documentation"
        else:
            priority, owner, reviewer = "P2", "Documentation", "Quality"
        queue.append({
            "unit": key, "source": source, "indexed_revision": row[4],
            "indexed_sha256": row[5], "indexed_span": row[6:8],
            "status": status, "priority": priority, "owner": owner, "reviewer": reviewer,
            "acceptance_criterion": (
                "reconcile_preimage_and_record_review"
                if status == "pending_revision_reconciliation" else "record_review"
            ),
        })
    return sorted(queue, key=lambda entry: (
        entry["priority"], entry["status"] != "pending_revision_reconciliation", entry["unit"]))


def documentary_dispositions(root, knowledge, units):
    """Aplica cada decisión únicamente a la identidad y preimagen revisadas."""
    control = audit.read(root, REVIEW)
    Draft202012Validator(audit.read(root, SCHEMA)).validate(control)
    reviews = audit.index_unique(control["reviews"], "unit")
    by_unit = audit.index_unique([{"unit": row[0], "row": row} for row in knowledge], "unit")
    results = []
    for key, review in sorted(reviews.items()):
        unit = units.get(key)
        if not unit or unit["path"] != review["path"]:
            raise ValueError(f"Unknown review authority: {key}")
        row = by_unit[key]["row"]
        current = (unit["sha256"] == review["indexed_sha256"] and
                   row[9] in ("same_span", "relocated_exact", "render_adornment_only"))
        prior = row[11]
        if current:
            row[11] = "reviewed_documentary"
            row[12] = review["basis"]
        else:
            row[11] = "pending_revision_reconciliation"
            row[12] = "La unidad cambió; la adjudicación previa no se transfiere."
        results.append([
            key, review["path"], review["indexed_sha256"], prior,
            review["disposition"], row[11], review["basis"], control["source_cut"], REVIEW,
        ])
    return control, results


def preserve_original_cohort(root, knowledge):
    """Reconcilia la cohorte original sin reconstruirla desde contadores."""
    authority = "doc/project-management/planning/requirements/pending-unit-cohort.json"
    record = audit.read(root, authority)
    ids = record["units"]
    if record["count"] != 436 or len(ids) != 436 or len(set(ids)) != 436:
        raise ValueError("Original 436-unit population changed")
    audit.git(root, "merge-base", "--is-ancestor", record["source_candidate"], "HEAD")
    by_unit = {row[0]: row for row in knowledge}
    if not set(ids) <= by_unit.keys():
        raise ValueError("Missing preserved unit identity")
    return [[key, by_unit[key][1], by_unit[key][2], by_unit[key][5],
             by_unit[key][11], by_unit[key][12], authority] for key in ids]


def compare_phases(data):
    """Conciliar las etapas por caso, sin contarlas como corridas independientes."""
    compared = {}
    for family in ("audio", "headers"):
        by_phase = {phase: data[phase][family]["tests"] for phase in ("red", "green", "refactor")}
        if any(values.keys() != by_phase["green"].keys() for values in by_phase.values()):
            raise ValueError(f"Phase population changed: {family}")
        for phase, tests in by_phase.items():
            if any(type(value) is not bool for value in tests.values()):
                raise ValueError(f"Invalid case verdict: {phase}/{family}")
            record = data[phase][family]
            if record["total"] != len(tests) or record["passed"] != sum(tests.values()):
                raise ValueError(f"Case totals do not reconcile: {phase}/{family}")
        if by_phase["green"] != by_phase["refactor"]:
            raise ValueError(f"Refactor changed the oracle: {family}")
        for name in sorted(by_phase["green"]):
            if name in compared:
                raise ValueError(f"Duplicate case identity: {name}")
            compared[name] = (family, *[values[name] for values in by_phase.values()])
    return compared


def retained_campaign(root, control, sheets, edges):
    """Agrega resultados históricos y enlaces individuales con límites explícitos."""
    spec = control["bounded_replay"]
    path = spec["result"]
    original = root / path
    original_bytes = original.read_bytes()
    payload = audit.read(root, path)
    checked = audit.read(root, spec["verification"])
    if (not checked["structural_match"] or checked["native_execution"] or
            checked["source_result_sha256"] != audit.digest(original_bytes) or
            checked["verifier_sha256"] != audit.digest((root / spec["verifier"]).read_bytes())):
        raise ValueError("The retained campaign no longer matches its verification")
    historic = audit.read(root, spec["recovery_identity"])["head"]
    # El manifiesto de etapa dice worktree. El commit del expediente se
    # registra como custodia, no como revisión comprobada de ejecución.
    compared = compare_phases(payload)
    cases = sheets["Test Cases"]["rows"]
    existing_case_ids = {row[0] for row in cases}
    priorities = {row[0]: row for row in sheets["Coverage Report"]["rows"]}
    phases = []
    linked_reqs = set()
    for name, (family, red, green, refactor) in compared.items():
        if name in existing_case_ids:
            raise ValueError(f"Case identifier already in current projections: {name}")
        source = spec["source_authority"][family]
        limit = "Oráculo histórico reverificado con dobles; sin ejecución nativa ni nueva corrida brs."
        locator = f"{path}#/green/{family}/tests/{name}"
        result = "PASS" if green else "FAIL"
        cases.append([
            name, spec["population"], name, result, "historical_source_with_doubles",
            source, locator, None, limit, "retained_history", None, "not_adjudicated",
        ])
        sheets["Evidence Register"]["rows"].append([
            name, name, path, audit.digest(original_bytes), len(original_bytes), "retained_campaign",
            historic, "available", "indexed_bytes", "retained_history", spec["verification"],
        ])
        edges.append([path, "EVIDENCES", name, "retained_history", spec["verification"]])
        verdicts = ["PASS" if bit else "FAIL" for bit in (red, green, refactor)]
        phases.append([name, family, *verdicts, source, spec["verification"], historic, limit])
        link = spec["links"].get(name)
        if link:
            req = link["requirement"]
            if link["family"] != family or red or not green or req not in priorities:
                raise ValueError(f"Retained case does not support its proposed claim: {name}")
            cases[-1][8] = f"{link['bound']} {limit}"
            edges.append([name, "VERIFIES", req, "historical_simulation", source])
            linked_reqs.add(req)
    if not spec["links"].keys() <= compared.keys():
        raise ValueError("Retained case links are missing their oracles")
    for req in linked_reqs:
        row = priorities[req]
        row[4] = "historical_simulation"
        row[5] = "Oráculo por caso cotejado. No acredita HTTP, entrega o Roku nativos."
    audit.add(sheets, "Retained Phase Comparison", [
        "Case", "Family", "RED", "GREEN", "REFACTOR", "Documentary authority",
        "Independent readback", "Custody commit", "Boundary",
    ], phases, "Una fila por caso; importar una sola disposición en Test Cases.")
    return {"cases": len(phases), "individual_trace_links": len(spec["links"]),
            "per_phase": {phase: dict(Counter(row[col] for row in phases))
                          for phase, col in (("red", 2), ("green", 3), ("refactor", 4))}}

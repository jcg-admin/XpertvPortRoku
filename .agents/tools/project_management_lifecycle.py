"""Valida decisiones de ciclo de vida acotadas a un entregable verificable."""

CONTROL = "doc/project-management/planning/quality/coordination-lifecycle-adjudication.json"
FOLLOWUP = "doc/project-management/planning/quality/post-milestone-adjudication.json"
LEDGER = "doc/project-management/planning/quality/operational-transition-ledger.json"
QUALIFICATION = "doc/project-management/planning/quality/completion-qualification.json"
ACCEPTANCE = "doc/project-management/planning/quality/completion-acceptance.json"
CUSTODY_QUALIFICATION = "doc/project-management/planning/quality/recovered-qualification.json"
CUSTODY_ACCEPTANCE = "doc/project-management/planning/quality/recovered-acceptance.json"
CUSTODY_READY = "doc/project-management/planning/quality/recovered-ready.json"
CUSTODY_START = "doc/project-management/planning/quality/recovered-started.json"
SCOPED_SOURCES = (CONTROL, FOLLOWUP, CUSTODY_READY, CUSTODY_START, QUALIFICATION, ACCEPTANCE,
                  CUSTODY_QUALIFICATION, CUSTODY_ACCEPTANCE)


def active_reviews(root, audit):
    """Sólo proyecta decisiones activadas por una transición versionada."""
    sources = {event.get("decision_source") for event in audit.read(root, LEDGER)["events"]}
    reviews = {}
    for source in SCOPED_SOURCES:
        if source in sources:
            reviews.update(audit.index_unique(audit.read(root, source)["reviews"], "task"))
    return reviews

STAGES = {
    "ready_verified": (
        "ready", {"refinement", "review", "reviewed_residuals", "blocked", "blocked_dependency"},
        {"criteria", "inputs", "dependencies", "ownership", "resources", "write_scope"},
    ),
    "execution_started": (
        "in_progress", {"ready"}, {"run_identity", "authorized_scope"},
    ),
    "qualification_verified": (
        "qualification", {"review", "reviewed_residuals", "in_progress", "lab_work_verified",
                          "documentary_qualification", "blocked_dependency"},
        {"criteria", "reproduction", "evidence", "boundary"},
    ),
    "work_reopened": ("refinement", {"accepted"}, {"change_authority", "verified_trigger"}),
    "acceptance_granted": (
        "accepted", {"qualification"},
        {"criteria", "regression", "custody", "documentation", "registers", "independent_review"},
    ),
}


def assess_transition(task, from_state, code, decision):
    """Impedir que un estado, por sí solo, satisfaga sus propios controles."""
    destination, allowed, required = STAGES[code]
    gates = decision.get("gates", {})
    if (from_state not in allowed or set(gates) != required
            or any(value.get("result") != "met" or not value.get("observation")
                   or not value.get("locator") for value in gates.values())
            or decision.get("authority") != "XPR-COORD-01"
            or decision.get("scope") not in {"documentary_deliverable", "isolated_lab", "product"}
            or not decision.get("criteria") or not decision.get("boundary")):
        raise ValueError(f"Unsatisfied lifecycle gate: {task} / {code}")
    if any(c.get("result") != "met" or not c.get("observation") for c in decision["criteria"]):
        raise ValueError(f"Unsatisfied task criterion: {task}")
    if ((code == "qualification_verified" and from_state == "blocked_dependency")
            or (code == "ready_verified" and from_state in {"blocked", "blocked_dependency"})) and not decision.get("dependency_resolved"):
        raise ValueError(f"No verified dependency resolution: {task}")
    if code == "work_reopened" and not decision.get("reopening_reason"):
        raise ValueError(f"No explicit reason to reopen accepted work: {task}")
    if code == "acceptance_granted":
        proof = decision.get("acceptance_authority", {})
        if (proof.get("scope") != decision["scope"] or proof.get("verdict") != "accept"
                or not proof.get("locator") or decision.get("residuals_in_scope") != []):
            raise ValueError(f"No explicit scoped acceptance: {task}")
    return destination

"""Valida decisiones de ciclo de vida acotadas a un entregable verificable."""

CONTROL = "doc/project-management/planning/quality/coordination-lifecycle-adjudication.json"

STAGES = {
    "ready_verified": (
        "ready", {"refinement", "review", "reviewed_residuals", "blocked_dependency"},
        {"criteria", "inputs", "dependencies", "ownership", "resources", "write_scope"},
    ),
    "execution_started": (
        "in_progress", {"ready"}, {"run_identity", "authorized_scope"},
    ),
    "qualification_verified": (
        "qualification", {"review", "reviewed_residuals", "in_progress", "lab_work_verified",
                          "documentary_qualification"},
        {"criteria", "reproduction", "evidence", "boundary"},
    ),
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
    if code == "acceptance_granted":
        proof = decision.get("acceptance_authority", {})
        if (proof.get("scope") != decision["scope"] or proof.get("verdict") != "accept"
                or not proof.get("locator") or decision.get("residuals_in_scope") != []):
            raise ValueError(f"No explicit scoped acceptance: {task}")
    return destination

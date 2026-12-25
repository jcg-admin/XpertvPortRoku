"""Admite casos históricos por escenario, no por agregado ni por inferencia."""

import project_management_reconciliation as audit

CONTROL = ".agents/workspace/agent-engineering/runs/coord-post-milestone/catalog-population.json"
LOG = "research/runs/catalog.log"
CONTRACT = "doc/analysis/catalog.rst"
EXPECTED = {
    "REC-01": ("F-01", ("network 1223 [1,2,3]", "malformed 1223 [1,2,3]",
                        "missing 1223 [1,2,3]", "stale [1]")),
    "REC-02": ("F-02", ("renew 2", "leave 1", "ordinary 1", "debug 1", "repeat 2")),
}


def parse(raw, record):
    """Verifica la población, etiquetas, orden, observables y alcance original."""
    lines = raw.decode().splitlines()
    if (len(lines) != 20 or lines[10] != "Actual"
            or lines[0] != record["historical_baseline_label"]
            or record["comparison_execution_revision"] is not None
            or record["source"] != LOG or record["source_sha256"] != audit.digest(raw)
            or record["additional_executions"] != 0):
        raise ValueError("Historical catalog provenance differs")
    cases = []
    for requirement, (contract, expected) in EXPECTED.items():
        for observed in expected:
            label, value = observed.split(" ", 1)
            current_line = len(cases) + 12
            historical_line = current_line - 10
            old_label, before = lines[historical_line - 1].split(" ", 1)
            if old_label != label or lines[current_line - 1] != observed:
                raise ValueError(f"Historical catalog oracle differs: {label}")
            cases.append({
                "label": label, "contract": contract, "requirement": requirement,
                "use_case": "UC-01", "baseline_line": historical_line,
                "baseline_observation": before, "comparison_line": current_line,
                "comparison_observation": value,
            })
    if cases != record["individual_cases"]:
        raise ValueError("Historical catalog case population differs")
    return cases


def load(root):
    """Rechaza cambios de la bitácora desde la base preservada."""
    record = audit.read(root, CONTROL)
    raw = (root / LOG).read_bytes()
    if raw != audit.git(root, "show", f"{record['review_revision']}:{LOG}"):
        raise ValueError("Historical catalog log was changed")
    return parse(raw, record)

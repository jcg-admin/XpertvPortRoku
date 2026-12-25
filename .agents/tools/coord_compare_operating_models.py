"""Coteja el candidato contra la línea base recuperada, sin editar Excel."""

import argparse
import hashlib
import json
from pathlib import Path

import project_management_reconciliation as audit


def main():
    """Emite un comprobante del contraste verificable de dos modelos."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline", type=Path)
    parser.add_argument("candidate", type=Path)
    parser.add_argument("ledger", type=Path)
    args = parser.parse_args()
    data = args.baseline.read_bytes()
    ledger = json.loads(args.ledger.read_bytes())
    digest = hashlib.sha256(data).hexdigest()
    if digest != ledger["baseline_model_sha256"]:
        raise ValueError("Baseline model bytes do not match the accepted receipt")
    old, new = json.loads(data), json.loads(args.candidate.read_bytes())

    def index(model, key):
        return audit.index_unique([{"id": r[0], "values": r} for r in model["sheets"][key]["rows"]])
    old_tasks, new_tasks = (index(m, "Task Board") for m in (old, new))
    assert old_tasks.keys() == new_tasks.keys()
    for key, row in old_tasks.items():
        assert row["values"][:14] == new_tasks[key]["values"][:14], key
    old_cases, new_cases = (index(m, "Test Cases") for m in (old, new))
    for key, row in old_cases.items():
        assert row["values"][:4] == new_cases[key]["values"][:4], key
    req = [set(index(m, "Candidate Catalog")) for m in (old, new)]
    assert req[0] == req[1] and len(req[0]) == 14
    legacy = ledger["baseline_comparison"]
    vals = [r["values"] for r in old_cases.values()]
    assert legacy["test_records"] == len(vals)
    assert legacy["test_records_undisposed"] == sum(r[11] == "not_adjudicated" for r in vals)
    assert legacy["current_undisposed"] == sum(r[11] == "not_adjudicated" and r[13] == "current" for r in vals)
    test_linkage = {
        i: next(r for r in m["sheets"]["Audit Findings"]["rows"] if r[0] == "TEST-LINKAGE")[3]
        for i, m in (("baseline", old), ("candidate", new))
    }
    print(json.dumps({
        "baseline_sha256": digest, "baseline_head": ledger["baseline_revision"],
        "candidate_head": new["summary"]["requirements_audit"]["source_head"],
        "historical_tasks_preserved": len(old_tasks),
        "historical_case_ids_and_verdicts_preserved": len(old_cases),
        "new_case_ids": sorted(new_cases.keys() - old_cases.keys()),
        "canonical_requirements_unchanged": len(req[0]), "test_linkage": test_linkage,
        "comparison": new["sheets"]["Increment Comparison"]["rows"],
        "operational": new["summary"]["operational"],
    }, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()

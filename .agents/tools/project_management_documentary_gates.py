"""Reproduce tres criterios documentales sobre el expediente versionado."""

import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path

import project_management_reconciliation as audit

REGISTER = "doc/project-management/planning/backlog/execution-register.json"
FILES = {
    "D01-03": "residual-priority-matrix.json",
    "D02-03": "sem-boundary-matrix.json",
    "D03-03": "encoder-spike-design.json",
}


def identities(rows, keys):
    """Conserva identidad compuesta, no empata solo por token."""
    return {tuple(row[key] for key in keys) for row in rows}


def observe(root, task, full_key):
    proof = next(x for x in task["state_evidence"]["evidence"]
                 if Path(x["path"]).name == FILES[full_key])
    data = (root / proof["path"]).read_bytes()
    if hashlib.sha256(data).hexdigest() != proof["sha256"]:
        raise ValueError(f"Documentary preimage changed: {full_key}")
    value = json.loads(data)
    if full_key == "D01-03":
        keys = ("component", "token", "signature", "artifact_sha256", "cil_sha256")
        population = identities(value["population"], keys)
        priorities = value["priority_contracts"]
        selected = identities((x["identity"] for x in priorities), keys)
        checks = {
            "identity_population": (len(population) == len(value["population"]) == 164),
            "levels": Counter(x["level"] for x in value["population"]) == {5: 130, 6: 34},
            "priority_population": len(selected) == len(priorities) == 27 and selected <= population,
            "priority_discriminants": all(
                x["identity"]["level"] == 5 and not x["promotion"]
                and all(x[k] for k in ("responsibility", "historical_preparation",
                                       "hypothesis", "harness", "promotion_condition"))
                for x in priorities
            ),
            "no_promotion": value["promotions"] == 0,
        }
    elif full_key == "D02-03":
        rows = value["rows"]
        checks = {
            "desktop_contracts": sorted(x["desktop"]["id"] for x in rows)
            == [f"D02-F{i:02}" for i in range(1, 7)],
            "roku_contracts": sorted(x["roku"]["id"] for x in rows)
            == [f"BR-{i:02}" for i in range(1, 7)],
            "observable_boundaries": set(value["dimensions"]) == {"SEM-01", "SEM-02", "SEM-04", "SEM-05"}
            and all(x["hypothesis"] and x["oracle"] and
                    set(x["oracle_by_dimension"]) <= set(value["dimensions"]) and
                    x["oracle_by_dimension"] for x in rows),
            "no_execution": value["executed"] is False,
        }
    elif full_key == "D03-03":
        src = value["source"]
        rows = value["rows"]
        actual = audit.git(root, "show", f"33648adc33f5792723d5ea441dcd17d1c825e78a:{src['path']}")
        checks = {
            "source_identity": audit.digest(actual) == src["sha256"],
            "encoder_order": value["selection_order"] == [row["detected"] for row in rows]
            == ["h264_qsv", "h264_nvenc", "h264_amf", "libx264"],
            "oracle_detects_mismatch": [(x["detected"], x["actual_c_v"])
                                        for x in rows if not x["static_match"]]
            == [("h264_amf", "libx264")] and "-c:v" in value["oracle"]["rule"],
            "execution_not_assumed": value["state"] == "PREPARED_NOT_AUTHORIZED_NOT_EXECUTED",
        }
    if not all(checks.values()):
        raise ValueError(f"Documentary proof failed: {full_key}: {checks}")
    return {"path": proof["path"], "sha256": proof["sha256"], "checks": checks}


def generate(root):
    """Devuelve comprobantes auditables sin ejecutar producto ni consumidores."""
    tasks = {x["id"]: x for x in audit.read(root, REGISTER)["tasks"]}
    return {f"XPR-TSK-ASIS-{key}": observe(root, tasks[f"XPR-TSK-ASIS-{key}"], key)
            for key in FILES}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.write_text(json.dumps(generate(Path(__file__).resolve().parents[2]),
                                      ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

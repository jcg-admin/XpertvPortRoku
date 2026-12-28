"""Adjudica alcances locales pequeños sin cerrar sus incrementos superiores."""

import json
from pathlib import PurePosixPath
import re

import project_management_reconciliation as audit
from project_management_remaining_work import named_rows
from project_management_runtime_moves import validate_fmp4_truncation

SOURCE = "doc/project-management/planning/quality/modular-completion.json"
STATES = {"completed_local", "awaiting_qualification"}
OWNER = "XPR-COORD-01"


def verify_observation(root, record):
    evidence = record["evidence"]
    path = PurePosixPath(evidence["path"])
    revision = evidence["revision"]
    if (path.is_absolute() or ".." in path.parts
            or not re.fullmatch(r"[0-9a-f]{40}", revision)
            or not re.fullmatch(r"[0-9a-f]{64}", evidence["sha256"])
            or type(evidence["passed"]) is not int or evidence["passed"] < 1):
        raise ValueError("Invalid modular completion evidence")
    audit.git(root, "merge-base", "--is-ancestor", revision, "HEAD")
    raw = audit.git(root, "show", f"{revision}:{path}")
    current = (root / path).resolve()
    if (not current.is_relative_to(root.resolve()) or audit.digest(raw) != evidence["sha256"]
            or raw != current.read_bytes()):
        raise ValueError("Modular completion evidence differs")
    lines = raw.decode().splitlines()
    count = evidence["passed"]
    if evidence["kind"] == "bright_script":
        passed = [json.loads(line[5:]) for line in lines if line.startswith("PASS ")]
        if (len(passed) != count or any(row["actual"] != row["expected"] for row in passed)
                or len({row["label"] for row in passed}) != count
                or any(line.startswith("FAIL ") for line in lines)
                or not any(re.fullmatch(r"FAILURES=\s*0", line) for line in lines)):
            raise ValueError("Invalid scoped BrightScript completion count")
    elif evidence["kind"] == "simulated_desktop_layout":
        if not (any(re.fullmatch(rf"Ran {count} tests? in .+", line) for line in lines)
                and lines[-1:] == ["OK"]):
            raise ValueError("Invalid scoped simulated Desktop completion count")
    elif evidence["kind"] == "local_fmp4_fragment_probe":
        if count != 1 or record["state"] != "completed_local":
            raise ValueError("A loopback fixture is one local observation")
        validate_fmp4_truncation(json.loads(raw))
    else:
        raise ValueError("Unknown modular completion medium")
    return str(path), revision, count, evidence["kind"], evidence["sha256"]


def rows_from_records(root, records, parents, obligations):
    """Exige un criterio bounded y pruebas, no un recuento de commits."""
    rows, used_paths, used_digests = [], set(), set()
    for key, record in audit.index_unique(records, "key").items():
        parent, state = record["parent"], record["state"]
        qualification = record["qualification_obligation"]
        if (not re.fullmatch(r"[a-z][a-z0-9]*(?:-[a-z0-9]+)+", key)
                or key in parents or state not in STATES or parent not in parents
                or parents[parent]["Planning kind"] != "increment" or record["owner"] != OWNER
                or record["physical"] != "NOT_RUN" or record["parent_closed"] is not False
                or not all(isinstance(record.get(field), str) and record[field].strip()
                           for field in ("criterion", "outcome", "residual"))
                or (state == "awaiting_qualification" and qualification not in obligations)
                or (state == "completed_local" and qualification is not None)):
            raise ValueError(f"Invalid modular completion disposition: {key}")
        evidence, revision, count, medium, digest = verify_observation(root, record)
        if evidence in used_paths or digest in used_digests:
            raise ValueError("Duplicate evidence in modular completion")
        used_paths.add(evidence)
        used_digests.add(digest)
        rows.append([key, parent, state, parents[parent]["PBI"], record["criterion"],
                     record["outcome"], evidence, revision, medium, count, record["residual"],
                     qualification, "NOT_RUN", "not_granted", record["owner"]])
    return rows


def apply(root, sheets, summary):
    if not (root / SOURCE).is_file():
        return
    plan = audit.read(root, SOURCE)
    if plan["authority"] != OWNER or plan["scope"] != "local_deliverable_criteria_not_parent_acceptance":
        raise ValueError("Modular completion authority or scope differs")
    audit.git(root, "merge-base", "--is-ancestor", plan["cutoff_base"], "HEAD")
    parents = audit.index_unique(named_rows(sheets["Modular Backlog"]), "Work key")
    obligations = {
        row["ID"] for row in named_rows(sheets["Action Register"])
        if row["Record kind"] == "direct_obligation" and row["State"] in {"qualification", "blocked"}
    }
    rows = rows_from_records(root, plan["items"], parents, obligations)
    sheets["Modular Completion"] = {
        "headers": ["Criterion identity", "Parent increment", "Scoped disposition", "PBI",
                    "Completion criterion", "Verified local outcome", "Evidence", "Evidence revision",
                    "Medium", "PASS (non-additive)", "Residual work", "Qualification obligation",
                    "Physical qualification", "PBI acceptance", "Owner"],
        "rows": rows,
        "note": ("Criterios terminados en su alcance. No se suman a padres, tareas, pruebas de campaña "
                 "ni obligaciones. No se adjudica producto, PBI ni dispositivo."),
    }
    summary["modular_completion"] = {
        state: sum(row[2] == state for row in rows) for state in sorted(STATES)
    }
    summary["modular_completion"]["parents_with_residual"] = len({row[1] for row in rows})
    for row in rows:
        sheets["Traceability Matrix"]["rows"].append(
            [row[6], "EVIDENCES", row[0], "local_completion_criterion", SOURCE])
        sheets["Traceability Matrix"]["rows"].append(
            [row[0], "REFINES_SCOPE", row[1], "scoped_completion", SOURCE])

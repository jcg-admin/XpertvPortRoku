"""Proyecta el trabajo modular nuevo sin cambiar las poblaciones históricas."""

import re
from pathlib import PurePosixPath

import project_management_reconciliation as audit
from project_management_source_paths import current_path

SOURCE = "doc/project-management/planning/backlog/modular-refinement.json"
OWNER = "XPR-COORD-01"
PRODUCTS = {"roku", "desktop"}
STATES = {"queued", "in_progress", "verified_local", "awaiting_qualification", "archived"}


def validated_rows(plan, known_pbis, known_tasks):
    """Valida identificadores, autoridad, alcance y dependencias verificables."""
    if (plan.get("assignment") != OWNER or plan.get("historical_task_count") != 108
            or not plan.get("decision_authority") or not plan.get("quality_gate")):
        raise ValueError("Invalid modular backlog control")
    records = audit.index_unique(plan["items"], "key")
    if not records:
        raise ValueError("Empty modular backlog")
    expanded = "scope_revision" in plan
    workstreams = {item.get("group") for item in records.values() if item.get("kind") == "workstream"}
    extra_groups = {"architecture"}
    for key, item in records.items():
        if (not re.fullmatch(r"[a-z][a-z0-9]*(?:-[a-z0-9]+)+", key)
                or item.get("product") not in PRODUCTS or item.get("owner") != OWNER
                or item.get("pbi") not in known_pbis or known_tasks.get(item.get("parent_task")) != item.get("pbi")
                or item.get("state") not in STATES or item.get("acceptance") != "not_granted"
                or item.get("priority") not in {"P0", "P1", "P2"}
                or not all(isinstance(item.get(field), str) and item[field].strip()
                           for field in ("title", "entry", "done", "test", "residual"))):
            raise ValueError(f"Invalid modular task: {key}")
        if expanded and (
            item.get("kind") not in {"workstream", "increment"}
            or item.get("group") not in (workstreams | extra_groups)
            or item.get("executor") != OWNER
            or item.get("executor_scope") not in {"assigned", "owner_pending_assignment"}
            or not all(isinstance(item.get(field), str) and item[field].strip()
                       for field in ("context", "disposition"))
            or (item["state"] == "in_progress") != (item.get("executor_scope") == "assigned")
        ):
            raise ValueError(f"Invalid modular ownership or scope: {key}")
        evidence = item["evidence"]
        if (item["state"] != "queued" and not evidence
                or any(not isinstance(path, str) or not path
                       or PurePosixPath(path).is_absolute() or ".." in PurePosixPath(path).parts
                       for path in evidence)):
            raise ValueError(f"Invalid modular evidence: {key}")
        deps = item["dependencies"]
        if len(deps) != len(set(deps)) or any(dep not in records for dep in deps):
            raise ValueError(f"Invalid modular dependency: {key}")
        if item["product"] == "roku" and any(records[dep]["product"] == "desktop" for dep in deps):
            raise ValueError(f"Roku cannot require Desktop: {key}")

    visiting, evaluated = set(), set()

    def visit(key):
        if key in visiting:
            raise ValueError(f"Cyclic modular dependency: {key}")
        if key not in evaluated:
            visiting.add(key)
            for predecessor in records[key]["dependencies"]:
                visit(predecessor)
            visiting.remove(key)
            evaluated.add(key)

    for key in records:
        visit(key)
    return [[key, item["product"], item["title"], item["pbi"], item["parent_task"], item["owner"],
             item["priority"], item["state"], item["entry"], item["done"], item["test"],
             " | ".join(item["dependencies"]), item["residual"], item["acceptance"], " | ".join(item["evidence"]), SOURCE,
             item.get("kind", "increment"), item.get("group"), item.get("executor", item["owner"]),
             item.get("executor_scope"), item.get("disposition"), item.get("context")]
            for key, item in records.items()]


def apply(root, sheets, summary, known_pbis):
    if not (root / SOURCE).is_file():
        return
    plan = audit.read(root, SOURCE)
    known_tasks = {row[0]: row[2] for row in sheets["Task Board"]["rows"]}
    if len(known_tasks) != plan["historical_task_count"]:
        raise ValueError("Historical task population changed")
    audit.git(root, "merge-base", "--is-ancestor", plan["starting_revision"], "HEAD")
    if plan.get("scope_revision"):
        audit.git(root, "merge-base", "--is-ancestor", plan["scope_revision"], "HEAD")
    rows = validated_rows(plan, known_pbis, known_tasks)
    for item in plan["items"]:
        for path in item["evidence"] + ([item["context"]] if item.get("context") else []):
            candidate = current_path(root, path)
            if not candidate.is_file() or not candidate.resolve().is_relative_to(root.resolve()):
                raise ValueError(f"Missing modular evidence: {path}")
    sheets["Modular Backlog"] = {
        "headers": ["Work key", "Product", "Task", "PBI", "Historical parent task", "Owner",
                    "Priority", "State", "Entry criteria", "Done criteria", "Test",
                    "Modular dependencies", "Residual", "Acceptance", "Evidence", "Source", "Planning kind",
                    "Workstream", "Executor", "Execution assignment", "Disposition", "Context"],
        "rows": rows,
        "note": plan["quality_gate"],
    }
    summary["modular_backlog"] = {
        "total": len(rows),
        "workstreams": sum(row[16] == "workstream" for row in rows),
        "increments": sum(row[16] == "increment" for row in rows),
        "queued": sum(row[16] == "increment" and row[7] == "queued" for row in rows),
        "in_progress": sum(row[16] == "increment" and row[7] == "in_progress" for row in rows),
        "historical_task_count": len(known_tasks),
    }

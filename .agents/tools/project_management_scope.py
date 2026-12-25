"""Proyecta enlaces simétricos sin tratar alcance documental como cobertura."""

from collections import defaultdict
import re

import project_management_reconciliation as audit

CONTROL = "doc/project-management/planning/requirements/operational-scope-links.json"
REPORT = ".agents/workspace/agent-engineering/runs/coord-operational-milestone/roku-case-review.json"


def append(row, column, *values):
    """Agrega claves únicas sin borrar enlaces de otras fuentes."""
    row[column] = " | ".join(sorted(set(filter(None, [*(row[column] or "").split(" | "), *values])))) or None


def apply(root, sheets, summary):
    """Cruza las vistas desde registros comunes y separa prueba de contexto."""
    def rows(name):
        return sheets[name]["rows"]

    authority = audit.read(root, CONTROL)
    audit.git(root, "merge-base", "--is-ancestor", authority["base"], "HEAD")
    task_rows = {r[0]: r for r in rows("Task Board")}
    backlog = {r[0]: r for r in rows("Product Backlog")}
    rtm = {r[0]: r for r in rows("Operational RTM")}
    edges = rows("Traceability Matrix")
    task_links = rows("Task Contract Links")
    requirements_by_pbi = defaultdict(set)
    seen = set()

    def project(req, task, pbi, source, basis):
        if req not in rtm or pbi not in backlog:
            raise ValueError(f"Unknown trace endpoint: {req} / {pbi}")
        requirements_by_pbi[pbi].add(req)
        append(rtm[req], 5, pbi)
        if task:
            if task_rows[task][2] != pbi:
                raise ValueError(f"Task and PBI disagree: {task} / {pbi}")
            append(task_rows[task], 22, req)
            append(rtm[req], 6, task)
            identity = req, task
            if identity not in seen:
                task_links.append([req, task, pbi, basis, source])
                edges.append([task, "ADDRESSES", req, basis, source])
                seen.add(identity)

    for r in rows("Test Cases"):
        if r[10] and r[13] == "current" and r[15] and r[16]:
            project(r[10], r[16], r[15], r[6], "individual_test_scope")
    for link in authority["links"]:
        path = link["path"]
        task = link["task"]
        frozen = audit.git(root, "show", f"{authority['base']}:{path}")
        current = frozen
        if render_revision := link.get("render_revision"):
            audit.git(root, "merge-base", "--is-ancestor", render_revision, "HEAD")
            current = audit.git(root, "show", f"{render_revision}:{path}")

            def without_adornments(raw):
                return [line for line in raw.splitlines()
                        if not re.fullmatch(rb"([-~=^])\1{2,}", line)]

            if without_adornments(current) != without_adornments(frozen):
                raise ValueError(f"Render revision changed authority text: {path}")
        if current != (root / path).read_bytes():
            raise ValueError(f"Documentary authority changed: {path}")
        loc, _ = audit.location(root, path, link["task_anchor"])
        if link["criterion"].encode() not in frozen:
            raise ValueError(f"Documentary criterion missing: {task}")
        project(link["requirement"], task, task_rows[task][2], loc, "documented_task_scope")
    sheets["Product Backlog"]["headers"].append("Requirements addressed")
    for key, row in backlog.items():
        row.append(" | ".join(sorted(requirements_by_pbi[key])) or None)
    for req, pbi in sorted((req, pbi) for pbi, reqs in requirements_by_pbi.items() for req in reqs):
        edges.append([pbi, "ADDRESSES", req, "documented_scope_projection", CONTROL])
    for key in ["R01-08", "R02-08", "R05-08", "D01-09", "D02-09", "D03-09", "Q01-07", "Q02-07"]:
        task = "XPR-TSK-ASIS-" + key
        src = "doc/project-management/planning/product-characterization.rst"
        if task not in task_rows or key not in (root / src).read_text(encoding="utf-8"):
            raise ValueError(f"Missing directed scope: {task}")
        edges.append(["XPR-KU-00486", "CONTEXT_FOR", task, "documented_scope_not_acceptance", src])

    report = audit.read(root, REPORT)
    archived = {(r["evidence_path"], r["evidence_line"]): r for r in report["cases"]}
    suite_rows = [r for r in rows("Test Cases") if r[1] == "Roku local vigente" and r[13] == "current"]
    if len(archived) != len(suite_rows) or len(suite_rows) != report["total"]:
        raise ValueError("Incomplete reviewed Roku population")
    read_sources = {}
    contextual = 0
    characterized = 0
    for r in suite_rows:
        path, line = r[6].rsplit(":", 1)
        item = archived[(path, int(line))]
        if (r[2], r[3], r[7]) != (item["label"], item["result"], item["run_revision"]):
            raise ValueError(f"Roku case identity mismatch: {r[0]}")
        source, revision = item["oracle_path"], item["run_revision"]
        if (revision, source) not in read_sources:
            read_sources[revision, source] = audit.git(root, "show", f"{revision}:{source}").decode().splitlines()
        line = item["oracle_line"]
        if read_sources[revision, source][line - 1].strip() != item["oracle"]:
            raise ValueError(f"Roku oracle does not match source: {r[0]}")
        if r[17] == "campaign_context":
            contextual += 1
            r[18] = f"{source}:{line}"
            r[8] += " " + item["technical_discriminant"] + ". " + item.get("reason", "Candidato acotado; no se registra como verificación.")
            candidate = item.get("candidate")
            if candidate:
                req, pbi = candidate["requirement"], candidate["pbi"]
                if req not in rtm or pbi not in backlog or r[3] != "PASS":
                    raise ValueError(f"Invalid scoped Roku characterization: {r[0]}")
                append(rtm[req], 9, r[0])
                r[15] = pbi
                edges.append([r[0], "CHARACTERIZES", req, "bounded_source_double", f"{source}:{line}"])
                characterized += 1
    summary["trace_scope"] = {"task_requirement_pairs": len(seen),
                              "task_rows_with_requirements": sum(bool(r[22]) for r in task_rows.values()),
                              "roku_context_cases_reviewed": contextual,
                              "roku_bounded_characterizations": characterized}

    desktop_path = ".agents/workspace/product-characterization/runs/coord-execution-populations/desktop/results.log"
    desktop = (root / desktop_path).read_text(encoding="utf-8").splitlines()
    if len(desktop) != 78:
        raise ValueError("Incomplete reviewed Desktop population")
    desktop_rules = {
        **{i: ("D04", "sequenced_installer_publication", "doc/architecture/installer-flow.rst")
           for i in (3, 5, 6, 7, 8, 10)},
        **{i: ("D05", "resource_retirement_and_recovery", "doc/architecture/installer-flow.rst")
           for i in (9, 12, 16)},
        **{i: ("D04", "installer_archive_or_envelope", "doc/architecture/desktop-delta.rst")
           for i in range(20, 62)},
        **{i: ("D02", "writer_decision_without_socket_delivery", "doc/architecture/bridge.rst")
           for i in (62, 63, 64, 65, 66, 69)},
    }
    observed = set()
    for r in rows("Test Cases"):
        if r[1] != "Desktop portable vigente" or r[13] != "current" or r[17] != "campaign_context":
            continue
        path, line = r[6].rsplit(":", 1)
        i = int(line)
        if path != desktop_path or desktop[i - 1] != f"{r[3]} {r[2]}" or i in observed:
            raise ValueError(f"Desktop case identity mismatch: {r[0]}")
        family, discriminant, source = desktop_rules[i]
        if not (root / source).is_file():
            raise ValueError(f"Unknown Desktop review authority: {source}")
        pbi = f"XPR-PBI-ASIS-{family}"
        r[15], r[18] = pbi, source
        r[8] += f" {discriminant}. Revisión por caso; no acredita cumplimiento individual."
        edges.append([r[0], "EXERCISES_SCOPE", pbi, "bounded_context", source])
        observed.add(i)
    if observed != desktop_rules.keys():
        raise ValueError("Incomplete reviewed Desktop context")
    summary["trace_scope"].update({"desktop_context_cases_reviewed": len(observed),
                                   "campaign_context_cases_reviewed": len(observed) + contextual})
    for row in rows("Audit Findings"):
        if row[0] == "TEST-LINKAGE":
            row[3] += f" {len(observed) + contextual}/412 contextos vigentes revisados por caso."
            row[5] = "Adjudicar el saldo histórico y superpuesto sin inferir cobertura."

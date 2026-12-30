"""Adjudica fuentes documentales y preserva el alcance de las pruebas retenidas."""

from collections import Counter
from pathlib import PurePosixPath
import os
import re
import subprocess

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


def _candidate_git(root, *args):
    """Consulta sólo objetos locales; una falta de evidencia invalida el par."""
    try:
        # No heredar redirecciones de repositorio, índice, objetos o config.
        env = {name: value for name, value in os.environ.items()
               if not name.upper().startswith("GIT_")}
        env.update(GIT_OPTIONAL_LOCKS="0", GIT_NO_REPLACE_OBJECTS="1",
                   GIT_NO_LAZY_FETCH="1", GIT_TERMINAL_PROMPT="0",
                   GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull,
                   GIT_CONFIG_SYSTEM=os.devnull, GIT_GRAFT_FILE=os.devnull)
        return subprocess.check_output(
            ["git", "--no-replace-objects", "-c", "protocol.allow=never",
             "-c", "core.fsmonitor=false", "-C", str(root), *args],
            env=env, stderr=subprocess.PIPE,
        )
    except subprocess.CalledProcessError as exc:
        raise ValueError("Candidate Git identity unavailable or unrelated") from exc


def _candidate_commit(root, revision):
    if not isinstance(revision, str) or not re.fullmatch(r"[a-f0-9]{40}", revision):
        raise ValueError("Candidate requires a full commit identity")
    if _candidate_git(root, "cat-file", "-t", revision).strip() != b"commit":
        raise ValueError("Candidate identity is not a commit")
    return revision


def _candidate_file(root, revision, path):
    if not isinstance(path, str) or not re.fullmatch(r"doc/[A-Za-z0-9_./-]+", path):
        raise ValueError("Invalid candidate document path")
    if any(part in ("", ".", "..") for part in path.split("/")):
        raise ValueError("Invalid candidate document path")
    if PurePosixPath(path).as_posix() != path:
        raise ValueError("Invalid candidate document path")
    tree = _candidate_git(root, "ls-tree", revision, "--", path)
    entries = tree.splitlines()
    if len(entries) != 1 or not entries[0].startswith((b"100644 blob ", b"100755 blob ")):
        raise ValueError("Candidate document is not one regular tracked file")
    return _candidate_git(root, "show", f"{revision}:{path}")


def _candidate_span(root, locator):
    keys = {"path", "revision", "first", "last", "sha256"}
    if not isinstance(locator, dict) or set(locator) != keys:
        raise ValueError("Invalid candidate span fields")
    revision = _candidate_commit(root, locator["revision"])
    data = _candidate_file(root, revision, locator["path"])
    lines = data.splitlines(keepends=True)
    first, last = locator["first"], locator["last"]
    if type(first) is not int or type(last) is not int or not 1 <= first <= last <= len(lines):
        raise ValueError("Invalid candidate span bounds")
    fragment = b"".join(lines[first - 1:last])
    if audit.digest(fragment) != locator["sha256"]:
        raise ValueError("Candidate span digest mismatch")
    return fragment


def _unique_candidate_offset(data, fragment):
    """Exige un tramo único alineado a líneas completas."""
    start = data.find(fragment) if fragment else -1
    if start < 0 or data.find(fragment, start + 1) >= 0:
        raise ValueError("Candidate successor is missing or ambiguous")
    end = start + len(fragment)
    if (start and data[start - 1:start] != b"\n") or (
        end < len(data) and data[end - 1:end] != b"\n"
    ):
        raise ValueError("Candidate successor does not align with full lines")
    return start, end


def validate_successor_candidates(root, units, candidates, *, head=None):
    """Valida identidad y genealogía de pares candidatos, no su significado.

    No consulta ni modifica decisiones, autoridades, estados o población.
    Sólo acepta sucesores disjuntos dentro del mismo archivo registrado;
    la revisión independiente y la adjudicación quedan fuera de este helper.
    """
    if not isinstance(candidates, list):
        raise ValueError("Candidate collection must be a list")
    actual_head = _candidate_git(root, "rev-parse", "HEAD").decode().strip()
    if head is None:
        head = actual_head
    if head != actual_head:
        raise ValueError("Candidate audit checkout changed")
    _candidate_commit(root, head)
    seen = set()
    occupied = {}
    validated = []
    for candidate in candidates:
        if not isinstance(candidate, dict) or set(candidate) != {"unit", "old", "successor"}:
            raise ValueError("Unexpected candidate fields")
        key = candidate["unit"]
        if not isinstance(key, str) or key not in units or key in seen:
            raise ValueError("Unknown or duplicate candidate unit")
        unit = units[key]
        old = candidate["old"]
        expected = {
            "path": unit["path"], "revision": unit["source_revision"],
            "first": unit["first"], "last": unit["last"], "sha256": unit["sha256"],
        }
        if old != expected:
            raise ValueError("Candidate historical identity differs from index")
        _candidate_span(root, old)
        successor = candidate["successor"]
        fragment = _candidate_span(root, successor)
        if successor["path"] != expected["path"] or successor["revision"] == expected["revision"]:
            raise ValueError("Candidate requires a later revision of the same document")
        _candidate_git(root, "merge-base", "--is-ancestor", expected["revision"], successor["revision"])
        _candidate_git(root, "merge-base", "--is-ancestor", successor["revision"], head)
        _unique_candidate_offset(_candidate_file(root, successor["revision"], successor["path"]), fragment)
        current = _candidate_file(root, head, successor["path"])
        start, end = _unique_candidate_offset(current, fragment)
        path_spans = occupied.setdefault(successor["path"], [])
        if any(start < other_end and other_start < end for other_start, other_end in path_spans):
            raise ValueError("Candidate successor mapping overlaps another unit")
        path_spans.append((start, end))
        seen.add(key)
        validated.append(key)
    if _candidate_git(root, "rev-parse", "HEAD").decode().strip() != head:
        raise ValueError("Candidate audit checkout changed")
    return validated


def documentary_dispositions(root, knowledge, units):
    """Aplica cada decisión únicamente a la identidad y preimagen revisadas."""
    from jsonschema import Draft202012Validator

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

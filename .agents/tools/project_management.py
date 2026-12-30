"""Concilia fuentes XPR para la vista de gestión sin otorgar autoridad."""

import argparse
import hashlib
import json
import re
import subprocess
from collections import Counter
from pathlib import Path

from jsonschema import Draft202012Validator

import execution_register
import planning_control
from project_management_text_continuation import project_workbook_model, validate_projection
import project_management_reconciliation
import project_management_reproduced
import project_management_populations
import project_management_audio
import project_management_d05_flags
import project_management_network_autonomy
import project_management_roku_physical
import project_management_roku_candidate
import project_management_roku_native
import project_management_portal
import project_management_functional
import project_management_direction
import project_management_autonomy
import project_management_adjudication
import project_management_catalog as catalog_history
import project_management_coordination as coordination
import project_management_completion as completion
import project_management_product_replay as current_replay
import project_management_scope
import project_management_operational
import project_management_pbi_status as pbi_status
import project_management_audit_populations as audit_populations
import project_management_view_consistency as view_consistency
import project_management_portable_adjudication as portable_adjudication
import project_management_native_qualification as native_qualification

ROOT = Path(__file__).resolve().parents[2]
MANAGEMENT = "doc/project-management/"
PLANNING = MANAGEMENT + "planning/"
BACKLOG = PLANNING + "backlog/"
CONTINUITY = PLANNING + "coordination-continuity.rst"
OBLIGATIONS = BACKLOG + "direct-obligations.json"
REGISTER = execution_register.REGISTER
KNOWLEDGE = "doc/knowledge-base/index.json"
TRACE = "doc/requirements/traceability.rst"
RUNS = ".agents/workspace/product-characterization/runs/"
REPLAY = RUNS + "roku-playback-ownership/case_results.json"
DESKTOP = RUNS + "worker-desktop-characterization-wave-four/case_results.json"
COORD_RUN = RUNS + "coord-roku-desktop-characterization/"
BASELINE = "6b463a28376e1a1191884c5d3d154463978377f1"
CUTOFF = "2026-12-24"
OWNER = "XPR-COORD-01"
TEMPLATE_SHA256 = "ddb0c54523fe9e471c1bc4994b692e1eb74dce1c3dfa210f9cd250589ee7291f"
STATES = {
    "awaiting_review": ("review", "materialized", "reported", "Revisar evidencia y adjudicar criterios."),
    "dispatched_not_received": ("refinement", "unknown", "unverified", "Conciliar el alcance sustituto; no esperar al Worker."),
    "partial_execution": ("in_progress", "materialized", "partial", "Verificar lo faltante del criterio original."),
    "blocked_by_dependencies": ("blocked", "blocked", "unverified", "Resolver o adjudicar dependencias concretas."),
    "replanning": ("refinement", "planned", "reported", "Conciliar el alcance según la directriz vigente."),
    "preparation_only": ("refinement", "planned", "unverified", "Completar precondiciones y adjudicar Ready."),
}


def git(root, *args):
    """Consulta datos de Git en la copia local."""
    return subprocess.check_output(["git", "-C", str(root), *args])


def load(root, path):
    """Lee una autoridad estructurada versionada."""
    return execution_register.load(root, path)


def path_digest(path):
    """Identifica bytes sin cargar archivos completos a memoria."""
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def index(entries):
    """Indexa sin perder filas con identidad repetida."""
    result = {entry["id"]: entry for entry in entries}
    if len(result) != len(entries):
        raise ValueError("Duplicate record identity")
    return result


def rst_rows(root, path):
    """Conserva los localizadores de filas en tablas RST simples."""
    lines = (root / path).read_text(encoding="utf-8").splitlines()
    current = []
    start = None
    for number, line in enumerate(lines, 1):
        if match := re.match(r"^   \* - (.+)$", line):
            if current:
                yield start, current
            start, current = number, [match[1]]
        elif current and (match := re.match(r"^     - (.+)$", line)):
            current.append(match[1])
        elif current:
            yield start, current
            current = []
    if current:
        yield start, current


def localize(path, line):
    """Forma un localizador legible para la vista."""
    return f"{path}:{line}"


def rst_view(root, path, pattern, status, synthetic_prefix=None):
    """Expone filas sin convertir su texto recuperado en aprobación."""
    found = []
    for line, cells in rst_rows(root, path):
        if not re.fullmatch(pattern, cells[0]):
            continue
        ref = localize(path, line)
        key = f"{synthetic_prefix}:{line}" if synthetic_prefix else cells[0]
        assertion = " | ".join(cells if synthetic_prefix else cells[1:])
        found.append([key, assertion, status, ref])
    return found


def test_results(root):
    """Proyecta casos individuales sin sumar etapas superpuestas."""
    rows, evidence = [], []
    replay = load(root, REPLAY)
    green = replay["stages"]["green"]
    for suite, group in green["suites"].items():
        for case in group["cases"]:
            rows.append([
                f"ROKU:{suite}:{case['log_line']}", "Roku local",
                case["case"], case["status"], suite, group["test"]["path"],
                f"{REPLAY}#/stages/green/suites/{suite}",
                green["revision"], group["limits"], "local_assertion",
            ])
    for case in replay["unexecuted"]:
        rows.append([
            f"ROKU:NOT_RUN:{case['case']}", case["runtime"], case["case"],
            case["status"], "unexecuted", case["source"]["path"],
            f"{REPLAY}#/unexecuted", case["source"]["revision"],
            case["limit"], "separate_boundary",
        ])
    desktop = load(root, DESKTOP)
    desktop_revision = load(root, COORD_RUN + "coord-reception.json")["worker_02"]["head"]
    for number, case in enumerate(desktop["cases"]):
        for field, profile in (
            ("net8_linux", "Desktop portable"), ("net48", "Windows/net48"),
        ):
            rows.append([
                f"{field}:{number + 1}", profile, case["name"], case[field],
                case["scope"], None, f"{DESKTOP}#/cases/{number}",
                desktop_revision, case.get(f"{field}_reason"),
                "compiled_only" if field == "net48" else "portable_case",
            ])
    for path, owner, key in [(REPLAY, "XPR-WORKER-01", green["revision"]),
                             (DESKTOP, "XPR-WORKER-02", desktop_revision)]:
        for number, row in enumerate(rows):
            if row[6].startswith(path + "#"):
                evidence.append([path, row[0], owner, key, number + 1])
    return rows, evidence



def historical_net48_compilation(report):
    """Adjudica compilación por caso sin inferirla de NOT_RUN."""
    cases = report["cases"]
    counts = report["net48"]
    executions = Counter(case["net48"] for case in cases)
    if (counts["total"] != len(cases)
            or executions != Counter(PASS=counts["passed"], FAIL=counts["failed"],
                                     NOT_RUN=counts["not_run"])):
        raise ValueError("Historical net48 execution population does not reconcile")
    compiled = {
        number for number, case in enumerate(cases)
        if case.get("net48_reason", "").rsplit("; ", 1)[-1] == "compiled"
    }
    if len(compiled) != counts["compiled"]:
        raise ValueError("Historical net48 compilation evidence does not reconcile")
    return compiled


def apply_historical_net48_compilation(root, sheets, summary):
    """Anexa evidencia de compilación al final, sin cambiar las columnas existentes."""
    report = load(root, DESKTOP)
    compiled = historical_net48_compilation(report)
    test_sheet = sheets["Test Cases"]
    historical_cases = {
        (f"net48:{number+1}", f"{DESKTOP}#/cases/{number}"): number
        for number in range(len(report["cases"]))
    }
    observed = set()
    test_sheet["headers"].append("Compilation evidence")
    for row in test_sheet["rows"]:
        key = row[0], row[6]
        status = None
        if row[1] == "Windows/net48" and row[13] == "historical":
            if key not in historical_cases or key in observed:
                raise ValueError("Unexpected historical net48 case identity")
            observed.add(key)
            if historical_cases[key] in compiled:
                status = "compiled"
        row.append(status)
    if observed != historical_cases.keys():
        raise ValueError("Historical net48 compilation cases missing from projection")
    summary["historical_net48_compilation"] = {
        "compiled": len(compiled),
        "total": len(historical_cases),
        "source": DESKTOP + "#/net48/compiled",
    }

def tracked_document_inventory(root):
    """Cuenta, clasifica y localiza cada archivo documental de la base."""
    paths = git(root, "ls-tree", "-rz", "--name-only", BASELINE, "--", "doc")
    docs = {path.decode() for path in paths.split(b"\0") if path}
    inventory = load(root, KNOWLEDGE)["documents"]
    known = {row["path"]: row for row in inventory}
    rows = []
    for path in sorted(docs):
        indexed = known.get(path, {})
        item = root / path
        digest = path_digest(item) if item.is_file() else None
        rows.append([
            path, path.split("/")[1], indexed.get("id"),
            indexed.get("title"), indexed.get("sha256"), digest,
            ("matches_index" if digest == indexed["sha256"] else "differs_from_index")
            if indexed and digest else "not_indexed" if digest else "missing",
        ])
    return rows


def read_obligations(root, backlog):
    """Verifica identidad, orden y enlaces sin duplicar tareas históricas."""
    data = load(root, OBLIGATIONS)
    schema = load(root, PLANNING + "schemas/direct-obligations.schema.json")
    Draft202012Validator(schema).validate(data)
    rows = list(index(data["items"]).values())
    if [x["order"] for x in rows] != list(range(1, len(rows) + 1)):
        raise ValueError("Unexpected work order")
    if any(not set(x["pbi_ids"]) <= backlog.keys() for x in rows):
        raise ValueError("Obligation points to a missing PBI")
    return data, rows


def target_doc(raw):
    """Recupera el destino documental explícito de una cita Sphinx."""
    match = re.search(r":doc:`(/[^ `]+)`", raw)
    return f"doc{match[1]}.rst" if match else None


def local_revision(root, path):
    """Preserva la revisión que introdujo los bytes vigentes de una fuente."""
    return git(root, "log", "-1", "--format=%H", "--", path).decode().strip()


def add(sheet_map, name, headers, rows, note=""):
    """Establece un contrato de columnas para construir el libro."""
    payload = list(rows)
    if any(len(row) != len(headers) for row in payload):
        raise ValueError(f"Invalid view shape: {name}")
    sheet_map[name] = {"headers": headers, "rows": payload, "note": note}


def audit_tasks(root, registry, backlog, refinement, obligations):
    """Adjudica la revisión operativa, no la aceptación de producto."""
    board, execution, evidence, dependencies, findings, relations = ([] for _ in range(6))
    source_revisions = {}
    task_ids = index(registry["tasks"])
    for task_id, task in task_ids.items():
        pointer = f"{REGISTER}#/tasks/{task_id}"
        status = task["observed_status"]
        flow, implementation, qualification, action = STATES[status]
        pbi = backlog[task["pbi_id"]]
        state = task["state_evidence"]
        original, projection, base, plan = None, None, None, None
        completed, outstanding, blockers = [], [], []
        if state:
            original = state["original_path"]
            projection = state["projection_path"]
            details = load(root, projection or original)
            base, plan = details["base_revision"], details["plan_revision"]
            blockers = details.get("blocker_refs", [])
            for step in details["steps"]:
                target = completed if step["status"] == "completed" else outstanding
                target.append(f"{step['step_id']}: {step['status']}")
            if not state["original_schema_valid"]:
                findings.append([
                    task_id, "Historical schema projection", "recorded",
                    "El original no satisface el esquema; la proyección validada no lo sustituye.",
                    original, "Conservar ambos y revisar antes de aceptar.",
                ])
        dependent = [(x, "required") for x in task["dependencies"]]
        dependent += [(x, "prior_evidence") for x in task["prior_evidence_tasks"]]
        for other, kind in dependent:
            dependencies.append([
                task_id, other, kind, task_ids[other]["observed_status"],
                "pending_adjudication" if kind == "required" else "historical_reference",
                pointer,
            ])
        if task["dependencies"] and flow == "in_progress":
            flow = "blocked"
            implementation = "blocked"
            action = "Adjudicar las dependencias obligatorias antes de continuar."
        if not task["acceptance"]:
            findings.append([
                task_id, "Missing acceptance criteria", "open",
                "Sin criterio observable en el contrato.",
                pointer, "Refinar con evidencia sin completar por inferencia.",
            ])
        linked = [x["id"] for x in obligations if task["pbi_id"] in x["pbi_ids"]]
        traced_requirements = []  # No se deriva un requisito de una coincidencia PBI/tema.
        board.append([
            task_id, task["title"], task["pbi_id"], OWNER,
            task["priority"] or pbi.get("priority"), flow, status,
            task["agent_id"], task["assignment"], "authorized",
            implementation, qualification, "historical",
            "available" if state else "unknown", "pending_review",
            " | ".join(task["acceptance"]), " | ".join(task["dependencies"]),
            " | ".join(blockers), " | ".join(linked), action,
            len(state["evidence"]) if state else 0, pointer,
            " | ".join(traced_requirements) or None,
            "not_adjudicated", "not_adjudicated",
        ])
        execution.append([
            task_id, task["dispatch"], task["authority"],
            refinement.get(task_id, {}).get("status"),
            " | ".join(completed), " | ".join(outstanding),
            task.get("reason"), original, projection, base, plan,
            " | ".join(task["write_scope"]), task["acceptance_granted"],
            "No hay veredicto individual en el estado histórico.", pointer,
        ])
        relations.append([task_id, "REALIZES", task["pbi_id"], "planning_link", pointer])
        for item in state["evidence"] if state else []:
            path = item["path"]
            if path not in source_revisions:
                source_revisions[path] = local_revision(root, path)
            evidence.append([
                task_id, item["reference"], path, item["sha256"], item["size"],
                task["agent_id"], source_revisions[path], "available",
                "verified_bytes", "reported_task_evidence", pointer,
            ])
            relations.append([path, "EVIDENCES", task_id, "verified_bytes", pointer])
    return board, execution, evidence, dependencies, findings, relations


def management_records(root, group):
    """Lee los registros RST existentes sin cambiar sus disposiciones."""
    for item in sorted((root / MANAGEMENT / "registers" / group).glob("xpr-*.rst")):
        raw = item.read_text(encoding="utf-8")
        fields = dict(re.findall(r"^:([^:\n]+):\s*(.+)$", raw, re.M))
        title = next(
            (s for s in raw.splitlines() if s and s[0].isalnum()), item.stem
        )
        yield [
            item.stem, title, fields.get("Estado", "ver registro"),
            item.relative_to(root).as_posix(), " | ".join(f"{k}: {v}" for k, v in fields.items()),
        ]


def document_discrepancy(root):
    """Contrasta la postimagen congelada con ediciones posteriores."""
    audit = load(root, COORD_RUN + "documentation-adjudication.json")["preexisting_audit"]
    example = audit["example"]
    path = example["target"]
    current = path_digest(root / path)
    revisions = git(root, "log", "--follow", "--format=%H", "--", path).decode().splitlines()
    candidates = []
    for rev in revisions:
        for name in (path, example["original"]):
            result = subprocess.run(
                ["git", "-C", str(root), "show", f"{rev}:{name}"],
                capture_output=True, check=False,
            )
            if result.returncode:
                continue
            digest = hashlib.sha256(result.stdout).hexdigest()
            if digest == example["expected"]["sha256"]:
                candidates.append({"revision": rev, "path": name})
    scoped = project_management_audio.verify(root, load(root, project_management_audio.CONTROL))
    return {
        "scoped_verification": scoped,
        "id": "DOC-POSTIMAGE", "path": path, "observed_sha256": current,
        "last_touch": local_revision(root, path),
        "expected_sha256": example["expected"]["sha256"],
        "matches_in_history": candidates,
        "historical_audit_result": audit["message"],
    }


def build(root):
    """Genera vistas trazables y resultados calculables a partir de autoridades."""
    root = root.resolve()
    registry = load(root, REGISTER)
    verified = execution_register.validate(root, registry)
    product = load(root, BACKLOG + "product-backlog.json")
    infrastructure = load(root, BACKLOG + "coordination-backlog.json")
    planning_control.validate(infrastructure)
    refinement = load(root, BACKLOG + "tasks.json")
    workspace = load(root, BACKLOG + "workspace-refinement.json")
    gates = load(root, PLANNING + "quality/readiness-and-completion.json")
    for payload, schema in [(product, "product-refinement"), (refinement, "task-refinement"),
                            (infrastructure, "coordination-backlog")]:
        Draft202012Validator(load(root, PLANNING + f"schemas/{schema}.schema.json")).validate(payload)
    pbi_index = index(product["items"] + infrastructure["items"])
    refinement_index = index(refinement["items"])
    obligation_data, obligations = read_obligations(root, pbi_index)
    board, execution, evidence, dependencies, findings, relations = audit_tasks(
        root, registry, pbi_index, refinement_index, obligations
    )
    docs = tracked_document_inventory(root)
    cases, case_evidence = test_results(root)
    for path in sorted({row[0] for row in case_evidence}):
        item = root / path
        digest, size = path_digest(item), item.stat().st_size
        for _, test_id, owner, revision, _ in (x for x in case_evidence if x[0] == path):
            evidence.append([
                test_id, path, path, digest, size, owner, revision, "available",
                "indexed_bytes", "characterization_case", path,
            ])
            relations.append([path, "EVIDENCES", test_id, "individual_result", path])
    functional = rst_view(
        root, "doc/requirements/functional-requirements.rst",
        r"REC-\d+", "candidate",
    )
    objectives = rst_view(
        root, "doc/business/business-objectives.rst", r"O[1-3]", "technical_objective"
    )
    rules = rst_view(root, "doc/requirements/business-rules.rst", r"RR-\d+", "candidate")
    stakeholders = rst_view(
        root, "doc/business/stakeholders-and-needs.rst",
        r"Usuario del canal|Operador del instalador y puente|Dirección|Coordinación y Workers",
        "inferred_or_governance_role",
    )
    nonfunctional = rst_view(
        root, "doc/requirements/supplementary-specification.rst",
        r"8 s.*|15\.5 s.*|Rango.*|Envelope.*|Compatibilidad.*",
        "observed_constraint", "NFR-SOURCE",
    )
    coverage = []
    catalog_cases = catalog_history.load(root)
    catalog_log = catalog_history.LOG
    catalog_document = catalog_history.CONTRACT
    for number, columns in rst_rows(root, TRACE):
        req = columns[0]
        if not re.fullmatch(r"REC-\d+", req):
            continue
        anchor = localize(TRACE, number)
        path = target_doc(columns[3])
        if path and (root / path).is_file():
            relations.append([req, "DERIVES_FROM", path, "documentary_candidate", anchor])
        observed_contract = columns[2]
        verification = "documentary_only"
        boundary = "No se acreditó enlace individual a caso ejecutado."
        if req in catalog_history.EXPECTED:
            for result in (item for item in catalog_cases if item["requirement"] == req):
                test_id = f"{result['contract']}:{result['label']}"
                line = f"{catalog_log}:{result['comparison_line']}"
                cases.append([
                    test_id, "Roku historical simulation", result["label"], "PASS",
                    "Catalog and renewal", ".agents/tools/catalog.py", line, None,
                    f"Histórico con dobles: {result['baseline_observation']} → "
                    f"{result['comparison_observation']}. Revisión de ejecución de «Actual» "
                    "no registrada; no se reejecutó para esta adjudicación.",
                    "historical_contract",
                ])
                evidence.append([
                    test_id, line, catalog_log, path_digest(root / catalog_log),
                    (root / catalog_log).stat().st_size, "Historical project evidence",
                    local_revision(root, catalog_log), "available", "indexed_bytes",
                    "historical_simulation", catalog_history.CONTROL,
                ])
                relations.extend([
                    [test_id, "VERIFIES", req, "historical_simulation", line],
                    [catalog_log, "EVIDENCES", test_id, "observed_log_lines", line],
                ])
            total_cases = sum(result["requirement"] == req for result in catalog_cases)
            observed_contract = f"{catalog_history.EXPECTED[req][0]}: {total_cases} de 9 escenarios históricos."
            verification = "historical_simulation"
            boundary = "Casos por observación de F-01/F-02 sin agregar el agregado ni acreditar Roku físico."
        else:
            findings.append([
                req, "Requirement test linkage", "open",
                "No se acredita el enlace individual en esta vista.",
                anchor, "Adjudicar el caso, revisión y alcance antes de contabilizar ejecución.",
            ])
        coverage.append([
            req, "functional_candidate", columns[1], observed_contract,
            verification, boundary, anchor,
        ])
    coverage.extend([row[0], row[2], None, None, "not_qualified",
                     "Parámetro observado, no SLA aprobado.", row[3]] for row in nonfunctional)
    for item in objectives:
        source = target_doc(item[1])
        if source and (root / source).is_file():
            relations.append([item[0], "DERIVES_FROM", source, "documentary_source", item[3]])
    for item in obligations:
        for pbi in item["pbi_ids"]:
            relations.append([item["id"], "REALIZES", pbi, "residual_planning_link", OBLIGATIONS])
    for task in board:
        for dependency in task[16].split(" | ") if task[16] else []:
            relations.append([
                dependency, "CONSTRAINS", task[0], "mandatory_dependency", task[21]
            ])
    for item in obligations:
        relations.append([CONTINUITY, "CONSTRAINS", item["id"], "operational_scope", CONTINUITY])
    superseded = load(root, COORD_RUN + "coordination-only-continuity.json")["worker_dispatches"]
    for dispatch, disposition in superseded.items():
        relations.append([CONTINUITY, "SUPERSEDES", dispatch, disposition, CONTINUITY])
    test_requirement = {a: b for a, kind, b, _, _ in relations if kind == "VERIFIES"}
    for case in cases:
        case.extend([test_requirement.get(case[0]),
                     "linked" if case[0] in test_requirement else "not_adjudicated"])
    discrepancy = document_discrepancy(root)
    findings.extend([
        ["D05", "Portable functional failure", "open", "El retiro borra un archivo reemplazante.",
         DESKTOP, "Reproducir y corregir en incremento técnico separado."],
        [discrepancy["id"], "Historical relocation postimage", "verified_documentary_evolution",
         "Preimagen, traslado, postimagen congelada y tres ediciones comprobados en Git.",
         project_management_audio.CONTROL, "El verificador general BLD07 no se modifica."],
        ["NATIVE", "Qualification pending", "open", "Roku físico y Windows/net48 no ejecutados.",
         CONTINUITY, "Esperar condiciones y autorización; mantener NOT_RUN."],
        ["TEST-LINKAGE", "Individual test requirement gaps", "open",
         f"{sum(row[-1] == 'not_adjudicated' for row in cases)} registros de prueba o frontera sin vínculo adjudicado a requisito.",
         TRACE, "Filtrar Test Cases por not_adjudicated; no hay equivalencia por tema."],
        ["TRACE-CHAIN", "Traceability gaps", "open",
         "Sin cadena probada objetivo → requisito → PBI → caso individual para los requisitos candidatos.",
         TRACE, "Establecer relaciones con evidencia documental explícita; no enlazar por similitud temática."],
        ["BLD07", "Institutional disposition unchanged", "open",
         "Obligaciones históricas de admisión y 37 originales X02 pendientes; no equivale a cualificación.",
         MANAGEMENT + "dashboard-detail.rst", "Conservar disposición y verificar originales en su control."],
    ])
    sheets = {}
    add(sheets, "Instructions", ["Stage", "How to use", "Authority"], [
        ["01 · Contexto", "Consulte Project Information, Business Drivers, Stakeholders y Scope.", CONTINUITY],
        ["02 · Planificación", "Filtre Product Backlog y Task Board. No sume refinamiento al registro operativo.", BACKLOG],
        ["03 · Verificación", "Consulte Test Cases y Evidence Register; distinga PASS, FAIL y NOT_RUN.", COORD_RUN + "review.rst"],
        ["04 · Auditoría", "Vea Traceability Matrix, Coverage Report y Audit Findings. El enlace documental no acredita ejecución.", TRACE],
        ["05 · Actualización", "Proponga cambios por ID, modifique el JSON/RST autorizado, revise el diff y regenere. El libro es una proyección, no una entrada.", MANAGEMENT + "project-management-workbook.rst"],
    ])
    add(sheets, "Project Information", ["Field", "Value", "Source"], [
        ["Project", "XpertvPortRoku", "AGENTS.md"],
        ["Control", obligation_data["control"], OBLIGATIONS],
        ["Version", obligation_data["version"], OBLIGATIONS],
        ["Assignment", obligation_data["assignment"], OBLIGATIONS],
        ["Operating owner", OWNER, CONTINUITY],
        ["Snapshot source", "XPR-COORD-SNAPSHOT-0001", CONTINUITY],
        ["Snapshot Git HEAD", BASELINE, CONTINUITY],
        ["Data cutoff", CUTOFF, CONTINUITY],
        ["Template SHA-256", TEMPLATE_SHA256, "traceability-matrix-template.xlsx"],
        ["Institutional promotion", "not_authorized", CONTINUITY],
    ])
    add(sheets, "Dashboard", ["Metric", "Value", "Basis"], [])
    generic = ["ID or source label", "Statement and source context", "Classification", "Locator"]
    add(sheets, "Business Drivers", generic, objectives)
    add(sheets, "Stakeholders", generic, stakeholders)
    add(sheets, "High Level Requirements", generic, [],
        "Sin catálogo de requisitos de alto nivel aprobados. Los objetivos O1–O3 se muestran en Business Drivers.")
    add(sheets, "Scope", ["Disposition", "Scope", "Authority"], [
        ["as_is", "Roku, Bridge e Installer: entender y cualificar comportamiento existente.", CONTINUITY],
        ["to_be", "Roku-only instalable con Developer Mode; sin anticipar C04.", PLANNING + "product-value-control.rst"],
        ["excluded", "Sin push, promoción, OTA, prueba física ni modificación de BLD07.", CONTINUITY],
    ])
    add(sheets, "Business Rules", generic, rules)
    add(sheets, "Business Requirements", generic, [],
        "No hay requisitos de negocio aprobados independientes ni validación de interesados.")
    add(sheets, "Functional Requirements", generic, functional)
    add(sheets, "Non Functional Requirements", generic, nonfunctional,
        "Restricciones técnicas observadas o de fixture. No son SLA aprobados.")
    add(sheets, "Product Backlog",
        ["ID", "Title", "Kind", "Parent", "Priority", "Source state", "Authority", "Objective", "Criteria", "Source"],
        [[x["id"], x["title"], family, x.get("feature_id") or x.get("epic_id"),
          x.get("priority"), x.get("state"), x.get("authorization"), x.get("objective"),
          " | ".join(x.get("acceptance", [])), BACKLOG + name]
         for family, entries, name in [
             ("epic", product["epics"], "product-backlog.json"),
             ("feature", product["features"], "product-backlog.json"),
             ("product_pbi", product["items"], "product-backlog.json"),
             ("coordination_pbi", infrastructure["items"], "coordination-backlog.json")]
         for x in entries])
    add(sheets, "Task Board", [
        "Task ID", "Title", "PBI", "Current owner", "Priority", "Reconciled flow",
        "Historical state", "Historical owner", "Historical assignment", "Authorization",
        "Implementation", "Qualification", "Validity", "Availability", "Adjudication",
        "Acceptance criteria", "Dependencies", "Reported blockers", "Residual obligations",
        "Next action", "Evidence refs", "Source", "Requirements", "DoR", "DoD",
    ], board, "Autorización de gestión; no ejecuta contratos históricos ni otorga aceptación.")
    add(sheets, "Execution Register", [
        "Task ID", "Historical dispatch", "Historical authority", "Refinement state",
        "Reported completed steps", "Reported pending steps", "Historical reason",
        "Original state", "Validated projection", "Execution base", "Plan revision",
        "Historical write scope", "Acceptance granted", "Test result boundary", "Source",
    ], execution)
    add(sheets, "Dependencies", [
        "Task ID", "Dependency ID", "Relation kind", "Historical dependency state",
        "Disposition", "Source",
    ], dependencies)
    add(sheets, "Deliverables", ["Delivery", "Disposition", "Revision", "Source"], [
        [name, "integrated_local_not_accepted", sha, COORD_RUN + "coord-reception.json"]
        for name, sha in load(root, COORD_RUN + "coordination-only-continuity.json")["integrated_candidate_heads"].items()
    ])
    add(sheets, "Traceability Matrix", ["From", "Relation", "To", "Evidence level", "Source"], relations)
    add(sheets, "Test Cases", [
        "Test ID", "Profile", "Case", "Result", "Suite or scope", "Test source",
        "Result source", "Execution revision", "Limit", "Coverage type",
        "Requirement ID", "Requirement linkage",
    ], cases)
    add(sheets, "Evidence Register", [
        "Subject", "Original reference", "Path", "SHA-256", "Bytes", "Provenance",
        "Git revision", "Availability", "Verification", "Kind", "Source",
    ], evidence)
    add(sheets, "Coverage Report", [
        "Requirement ID", "Classification", "Reported implementation", "Reported verification",
        "Coverage", "Boundary", "Source",
    ], coverage)
    add(sheets, "Compliance Matrix", ["Control", "Disposition", "Test or limitation", "Source"], [
        ["Historical evidence", "verified_bytes", f"{verified['evidence_references']} referencias verificadas.", REGISTER],
        ["BLD07", "unchanged", "No se otorga admisión, integración institucional ni promoción.", CONTINUITY],
        ["Workers", "not_active", "Se preserva procedencia histórica; no se emiten despachos.", CONTINUITY],
        ["Readiness and completion", "not_adjudicated", "Preservar criterios; ninguna tarea se acepta por recepción.", PLANNING + "quality/readiness-and-completion.json"],
        *[[f"DoR {i}", "criterion", item, PLANNING + "quality/readiness-and-completion.json"]
          for i, item in enumerate(gates["definition_of_ready"], 1)],
        *[[f"DoD {i}", "criterion", item, PLANNING + "quality/readiness-and-completion.json"]
          for i, item in enumerate(gates["definition_of_done"], 1)],
    ])
    add(sheets, "Audit Findings", ["ID or subject", "Finding", "Status", "Observation", "Evidence", "Next action"], findings)
    for name, folder in [
        ("Risks", "risks"), ("Issues", "issues"), ("Assumptions", "assumptions"),
        ("Decisions", "decisions"), ("Change Register", "changes"),
        ("Lessons Learned", "lessons-learned"), ("Lesson Applications", "lesson-applications"),
    ]:
        add(sheets, name, ["Record", "Title", "Source status", "Source", "Metadata"], management_records(root, folder))
    add(sheets, "Action Register", [
        "ID", "Order", "Topic", "State", "Owner", "PBI", "Acceptance", "Next action", "Source",
    ], [[row["id"], row["order"], row["title"], row["state"], OWNER, " | ".join(row["pbi_ids"]),
          row["acceptance"], row["next_action"], OBLIGATIONS] for row in obligations]
        + [[x[0], None, x[1], x[2], None, None, None, "Consultar registro histórico.", x[3]]
           for x in management_records(root, "actions")])
    add(sheets, "References", ["Kind", "Value", "Authority"], [
        ["relation", item, "doc/knowledge-base/traceability/semantic-relations.rst"]
        for item in ["DERIVES_FROM", "REALIZES", "VERIFIES", "EVIDENCES", "CONSTRAINS", "SUPERSEDES"]
    ] + [["state", item, "doc/knowledge-base/methodology/state-model.rst"]
         for item in gates["flow"]["states"] + ["blocked"]]
      + [["priority", item, BACKLOG + "product-backlog.json"] for item in ["P0", "P1", "P2"]]
      + [["test_result", item, COORD_RUN + "review.rst"] for item in ["PASS", "FAIL", "NOT_RUN"]])
    add(sheets, "Document Inventory", [
        "Path", "Area", "Knowledge ID", "Indexed title", "Indexed SHA-256",
        "Working SHA-256", "Index comparison",
    ], docs)
    add(sheets, "Historical Dispatches", ["Dispatch", "Assignment", "Historical recipient", "Contract", "SHA-256", "Task count"],
        [[key, item["assignment"], item["recipient"], item["contract_path"],
          item["contract_sha256"], len(item["task_ids"])] for key, item in registry["dispatches"].items()])
    add(sheets, "Workspace Refinement", ["ID", "PBI", "Title", "State", "Acceptance"],
        [[x["id"], x["pbi_id"], x["title"], x["status"], x["acceptance"]] for x in workspace["items"]])
    summary = {
        **verified,
        "document_count": len(docs),
        "management_document_count": sum(x[0].startswith(MANAGEMENT) for x in docs),
        "product_pbi": len(product["items"]),
        "coordination_pbi": len(infrastructure["items"]),
        "refinement_tasks": len(refinement_index),
        "refinement_overlap": len(refinement_index.keys() & index(registry["tasks"]).keys()),
        "execution_states": sum(bool(task["state_evidence"]) for task in registry["tasks"]),
        "test_results": {
            profile: dict(Counter(row[3] for row in cases if row[1] == profile))
            for profile in ("Roku local", "Desktop portable", "Windows/net48")
        },
        "relocation": discrepancy,
        "reconciled_flow": dict(Counter(row[5] for row in board)),
        "reference_revision": BASELINE,
        "documentary_cutoff": CUTOFF,
    }
    audit = project_management_reconciliation.validate_reconciliation(root, sheets, rst_rows)
    summary["requirements_audit"] = audit
    summary["document_count"] = audit["audited_paths"]
    summary["management_document_count"] = sum(
        row[0].startswith(MANAGEMENT) for row in sheets["Document Inventory"]["rows"]
    )
    project_management_reproduced.apply_reproduced_evidence(root, sheets, summary)
    project_management_populations.apply(root, sheets, summary)
    scoped_controls = [
        ("XPR-COORD-OBL-DOC", project_management_audio.CONTROL,
         "verified_documentary_evolution", "Control acotado; BLD07 conserva su regla."),
        ("XPR-COORD-OBL-PROFILES", RUNS + "coord-execution-populations/receipt.json",
         "verified_local_contractual_profiles", "Soporte local comprobado; X02 y ejecución nativa no se cierran."),
    ]
    for obligation, authority, code, bound in scoped_controls:
        file = root / authority
        sheets["Evidence Register"]["rows"].append([
            obligation, file.name, authority, path_digest(file), file.stat().st_size,
            OWNER, local_revision(root, authority), "available", "indexed_bytes", code, authority,
        ])
        sheets["Traceability Matrix"]["rows"].append([
            authority, "EVIDENCES", obligation, code, authority,
        ])
        sheets["Compliance Matrix"]["rows"].append([obligation, code, bound, authority])
    project_management_adjudication.apply(root, sheets, summary, registry)
    project_management_operational.apply(root, sheets, summary, registry)
    apply_historical_net48_compilation(root, sheets, summary)
    project_management_scope.apply(root, sheets, summary)
    coordination.apply(root, sheets, summary)
    current_replay.apply(root, sheets, summary)
    completion.project_criteria(root, sheets, summary)
    pbi_status.apply(root, sheets, summary)
    audit_populations.apply(root, sheets, summary)
    view_consistency.apply(root, sheets, summary)
    portable_adjudication.apply(root, sheets, summary)
    native_qualification.apply(root, sheets, summary)
    project_management_autonomy.apply(root, sheets, summary)
    project_management_direction.apply(root, sheets, summary, project_management_direction.read_direction(root))
    project_management_functional.apply(root, sheets, summary)
    project_management_portal.apply(root, sheets, summary)
    project_management_network_autonomy.apply(root, sheets, summary)
    project_management_d05_flags.apply(root, sheets, summary)
    project_management_roku_physical.apply(root, sheets, summary)
    project_management_roku_candidate.apply(root, sheets, summary)
    project_management_roku_candidate.apply_physical_and_successor(root, sheets, summary)
    project_management_roku_candidate.apply_hls_successor(root, sheets, summary)
    project_management_roku_native.apply(root, sheets, summary)
    project_management_roku_native.apply_catalog_finding(root, sheets, summary)
    project_management_roku_native.apply_catalog_candidate(root, sheets, summary)
    project_management_roku_native.apply_catalog_physical_observation(root, sheets, summary)
    project_management_roku_native.apply_parallel_qualification(root, sheets, summary)
    project_management_roku_native.apply_lab_startup_observation(root, sheets, summary)
    project_management_roku_native.apply_lab_continuity_observation(root, sheets, summary)
    project_management_roku_native.apply_lab_channel_switch(root, sheets, summary)
    project_management_roku_native.apply_consolidated_0005(root, sheets, summary)
    project_management_roku_native.apply_consolidated_physical(root, sheets, summary)
    project_management_roku_native.apply_parallel_increments(root, sheets, summary)
    project_management_roku_native.apply_c06_candidate(root, sheets, summary)
    project_management_roku_native.apply_c06_evidence_classes(root, sheets, summary)
    project_management_roku_native.apply_component_aliases(root, sheets, summary)
    project_management_roku_native.apply_product_identity(root, sheets, summary)
    project_management_roku_native.apply_build_architecture(root, sheets, summary)
    project_management_roku_native.apply_runtime_semantic_result(root, sheets, summary)
    project_management_roku_native.apply_scenegraph_ui(root, sheets, summary)
    project_management_roku_native.apply_strict_tdd(root, sheets, summary)
    project_management_roku_native.apply_portal_routing(root, sheets, summary)
    project_management_roku_native.apply_catalog_playback(root, sheets, summary)
    project_management_roku_native.apply_search_native(root, sheets, summary)
    project_management_roku_native.apply_direct_play(root, sheets, summary)
    project_management_roku_native.apply_local_continuity(root, sheets, summary)
    project_management_roku_native.apply_pause_continuity(root, sheets, summary)
    project_management_roku_native.apply_parallel_continuity(root, sheets, summary)
    project_management_roku_native.apply_physical_0006(root, sheets, summary)
    project_management_roku_native.apply_native_diagnostics_cut(root, sheets, summary)
    project_management_d05_flags.apply_flags_result(root, sheets, summary)
    import project_management_owned_distributables
    project_management_owned_distributables.apply(
        root, sheets, summary, project_management_roku_native.KEY, project_management_roku_native.TASK)
    import project_management_task_execution

    project_management_task_execution.apply(root, sheets, summary)
    import project_management_remaining_work

    project_management_remaining_work.apply(root, sheets, summary)
    import project_management_modular_completion

    project_management_modular_completion.apply(root, sheets, summary)
    import project_management_own_sprint

    project_management_own_sprint.apply(root, sheets, summary)
    return {"summary": summary, "sheets": sheets}


def main():
    """Emite un modelo reproducible del libro y, si se pide, el resumen."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--summary", type=Path)
    parser.add_argument("--review-queue", type=Path)
    args = parser.parse_args()
    model = build(ROOT)
    projected = project_workbook_model(model)
    validate_projection(projected)
    args.output.write_text(json.dumps(projected, ensure_ascii=False, indent=2) + "\n")
    if args.summary:
        args.summary.write_text(json.dumps(model["summary"], ensure_ascii=False, indent=2) + "\n")
    if args.review_queue:
        from project_management_semantic_review import review_queue

        units = review_queue(model["sheets"]["Knowledge Unit Audit"]["rows"])
        queue = {"revision": git(ROOT, "rev-parse", "HEAD").decode("ascii").strip(), "units": units}
        args.review_queue.write_text(json.dumps(queue, ensure_ascii=False, indent=2) + "\n")


if __name__ == "__main__":
    main()

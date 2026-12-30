"""Reconcilia requisitos, unidades y fuentes sin convertir censo en cobertura."""

import hashlib
import json
import os
import re
import subprocess
from collections import Counter, defaultdict
from pathlib import PurePosixPath

CONTROL = "doc/project-management/planning/requirements/reconciliation.json"
REGISTRY = "doc/knowledge-base/registry.json"
INDEX = "doc/knowledge-base/index.json"
PORTAL = "doc/requirements/portal-trust.rst"
QUALITY = "doc/quality/portal-contracts.rst"
OUTPUT = "doc/project-management/project-management.xlsx"
LES = ("doc/project-management/registers/lessons-learned/"
       "xpr-ll-0001-continuous-integration-and-qualification.rst")
BACKLOG = "doc/project-management/planning/backlog/"
TRACE = "doc/requirements/traceability.rst"
RENDER_ADORNMENT_REVISION = "4ea77dd05584c43b5d09e8a60e33ba45a44175ba"


def git(root, *args):
    """Consulta genealogía local sin alterar el checkout."""
    return subprocess.check_output(["git", "-C", str(root), *args])


def read(root, path):
    """Lee JSON de una ruta relativa al proyecto."""
    return json.loads((root / path).read_bytes())


def digest(data):
    """Identifica la preimagen exacta."""
    return hashlib.sha256(data).hexdigest()


def index_unique(rows, field="id"):
    """Rechaza pérdida por duplicación de identidad."""
    out = {}
    for row in rows:
        key = row[field]
        if key in out:
            raise ValueError(f"Duplicate {field}: {key}")
        out[key] = row
    return out


def location(root, path, anchor):
    """Resuelve localizador, sin utilizar el número de línea como identidad."""
    hits = [
        (i, line.strip()) for i, line in
        enumerate((root / path).read_text(encoding="utf-8").splitlines(), 1)
        if anchor in line
    ]
    if len(hits) != 1:
        raise ValueError(f"Missing or ambiguous source anchor: {path}: {anchor}")
    return f"{path}:{hits[0][0]}", hits[0][1]


def blocks(root, path, id_pattern):
    """Lee declaraciones RST con continuaciones, sin contar menciones."""
    lines = (root / path).read_text(encoding="utf-8").splitlines()
    pattern = re.compile(rf"^\* ({id_pattern}):\s*(.+)$")
    result = {}
    for i, line in enumerate(lines):
        match = pattern.fullmatch(line)
        if match is None:
            continue
        key, initial = match.groups()
        if key in result:
            raise ValueError(f"Duplicate source declaration: {key}")
        statement = [initial]
        for rest in lines[i + 1:]:
            if not rest.startswith("  ") or not rest.strip():
                break
            statement.append(rest.strip())
        result[key] = (" ".join(statement), f"{path}:{i + 1}")
    return result


def adornment_corrections(root):
    """Identifica las preimágenes del cambio editorial ya adjudicado."""
    revision = RENDER_ADORNMENT_REVISION
    predecessor = revision + "^"
    paths = git(root, "diff", "--name-only", "-z", predecessor, revision).decode()
    verified = {}
    pattern = re.compile(rb"(?P<mark>[-~=^])(?P=mark){2,}(?=\r?\n$)")

    def normalized(lines):
        return [pattern.sub(rb"\g<mark>", line) for line in lines]

    for path in paths.split("\0"):
        if not path.endswith(".rst") or not path.startswith("doc/"):
            continue
        current = (root / path).read_bytes()
        if current != git(root, "show", f"{revision}:{path}"):
            # Cambios posteriores no heredan la revisión de este corte.
            continue
        previous = git(root, "show", f"{predecessor}:{path}")
        if normalized(previous.splitlines(keepends=True)) != normalized(current.splitlines(keepends=True)):
            raise ValueError(f"Render correction changed knowledge text: {path}")
        verified[path] = previous
    return verified


def knowledge_inventory(root, catalog):
    """Concilia cada XPR-DOC/XPR-KU entre ambos registros y el árbol actual."""
    indexed = read(root, INDEX)
    registered = read(root, REGISTRY)
    docs = index_unique(indexed["documents"])
    by_path = index_unique(indexed["documents"], "path")
    registered_docs = index_unique(registered["documents"])
    units = index_unique(indexed["units"])
    registered_units = index_unique([
        dict(unit, document_id=doc["id"])
        for doc in registered_docs.values() for unit in doc["units"]
    ])
    if docs.keys() != registered_docs.keys() or units.keys() != registered_units.keys():
        raise ValueError("Knowledge registry and index differ in identity population")
    for doc_id, doc in docs.items():
        original = registered_docs[doc_id]
        if original["path"] != doc["path"] or [u["id"] for u in original["units"]] != doc["units"]:
            raise ValueError(f"Knowledge documents disagree: {doc_id}")
    for key, unit in units.items():
        original = registered_units[key]
        if any(original[k] != unit[k] for k in ("first", "last", "heading", "document_id")):
            raise ValueError(f"Knowledge locators disagree: {key}")
    revision = git(root, "rev-parse", "HEAD").decode().strip()
    tracked = {p.decode() for p in git(root, "ls-files", "-z", "--", "doc").split(b"\0") if p}
    head = {p.decode() for p in git(root, "ls-tree", "-rz", "--name-only", revision, "--", "doc").split(b"\0") if p}
    paths = sorted(tracked | head)
    families = {f"doc/{key}": value for key, value in catalog["managed_source_families"].items()}
    curated_units = {x["unit"] for bucket in ("requirements", "contracts", "observations")
                     for x in catalog[bucket]}
    output_docs, output_units = [], []
    pristine = {}
    for path in paths:
        item = root / path
        old = by_path.get(path)
        current = item.read_bytes() if item.is_file() else None
        current_sha = digest(current) if current is not None and path != OUTPUT else None
        role = old.get("role") if old else None
        extension = item.suffix
        if current is None:
            disposition, reason = "missing", "Ruta registrada en Git, no disponible en árbol."
        elif path == OUTPUT:
            disposition, reason = "generated_projection", "Se excluye su propio hash para evitar autorreferencia."
        elif path in families:
            disposition, reason = families[path], "Familia conciliada; revisar disposición individual de unidades."
        elif role in ("navigation", "generated_view") or item.name == "index.rst":
            disposition, reason = "supporting_navigation", "Índice o vista de navegación, no requisito independiente."
        elif extension in (".puml", ".svg"):
            disposition, reason = "supporting_model", "Diagrama; el RST autoritativo conserva decisiones y límites."
        elif extension in (".json", ".py", ".bat") or item.name == "Makefile":
            disposition, reason = "structured_or_build_source", "Fuente estructurada, esquema o mecanismo documental."
        else:
            disposition, reason = "pending_semantic_review", "Contenido no adjudicado a una familia operativa; revisar por unidad."
        output_docs.append([
            path, path.split("/")[1] if "/" in path[4:] else "root",
            old["id"] if old else None, old["title"] if old else None,
            old["sha256"] if old else None, current_sha,
            "matches_index" if old and old["sha256"] == current_sha else "differs_from_index" if old else "not_indexed",
            disposition, reason, "head" if path in head else "staged_addition", revision,
        ])
        if old and current is not None:
            pristine[path] = current
    adornments = adornment_corrections(root)
    for key, unit in sorted(units.items()):
        path = unit["path"]
        historical = git(root, "show", f"{unit['source_revision']}:{path}") if path not in pristine or digest(pristine[path]) != unit["document_sha256"] else pristine[path]
        lines = historical.splitlines(keepends=True)
        fragment = b"".join(lines[unit["first"] - 1:unit["last"]])
        if digest(fragment) != unit["sha256"]:
            raise ValueError(f"Knowledge unit bytes differ from the published index: {key}")
        current = pristine.get(path, b"")
        current_lines = current.splitlines(keepends=True)
        expected_offset = sum(len(x) for x in current_lines[:unit["first"] - 1])
        if current[expected_offset:expected_offset + len(fragment)] == fragment:
            pos, match = expected_offset, "same_span"
        elif current.count(fragment) == 1:
            pos, match = current.find(fragment), "relocated_exact"
        else:
            pos, match = None, "changed_or_ambiguous"
        first = None if pos is None else current[:pos].count(b"\n") + 1
        if first is None and (previous := adornments.get(path)) is not None:
            before = previous.splitlines(keepends=True)
            offset = sum(len(line) for line in before[:unit["first"] - 1])
            if previous[offset:offset + len(fragment)] == fragment:
                first = unit["first"]
            elif previous.count(fragment) == 1:
                first = previous[:previous.index(fragment)].count(b"\n") + 1
            if first is not None:
                match = "render_adornment_only"
        states = unit["states"]
        if unit["role"] in ("navigation", "generated_view"):
            disposition = "supporting_navigation"
            reason = "Elemento editorial; no define obligación o cobertura."
        elif match == "changed_or_ambiguous":
            disposition = "pending_revision_reconciliation"
            reason = "La preimagen histórica es auténtica; el tramo vigente no se identifica por igualdad exacta."
        elif key in curated_units:
            disposition = "source_of_curated_contract"
            reason = "La conciliación cita este XPR-KU; no implica adjudicar el resto del contenido."
        elif unit["role"] == "management_record":
            disposition = "management_record"
            reason = "Identidad de gestión preservada; no es requisito de producto."
        elif path in families:
            disposition = "classified_pending_semantic_review"
            reason = "Familia identificada. No se presume cobertura del contenido completo."
        else:
            disposition = "pending_semantic_review"
            reason = "Revisar significado de la unidad y registrar enlace o exclusión."
        excerpt = " ".join(" ".join(line.split()) for line in fragment.decode("utf-8").splitlines() if line.strip() and not re.fullmatch(r"[=~_-]+", line.strip()))[:230]
        output_units.append([
            key, unit["document_id"], path, unit["heading"], unit["source_revision"],
            unit["sha256"], unit["first"], unit["last"], first, match,
            families.get(path, unit["role"]), disposition, reason, excerpt,
            states["authorization"], states["implementation"], states["qualification"],
            states["validity"], states["availability"], unit.get("management_id"),
        ])
    return output_docs, output_units, units, revision


def add(sheets, name, headers, rows, note=""):
    """Asigna una vista con columnas y límites explícitos."""
    rows = list(rows)
    if any(len(x) != len(headers) for x in rows):
        raise ValueError(f"Unexpected view shape: {name}")
    sheets[name] = {"headers": headers, "rows": rows, "note": note}


def join_text(values):
    """Serializa un conjunto relacional sólo para visualización."""
    return " | ".join(sorted(set(values))) or None


def current_revision(root, path):
    """Localiza en Git la última revisión confirmada del archivo."""
    return git(root, "log", "-1", "--format=%H", "--", path).decode().strip() or None


def import_campaigns(root, definitions, sheets, edges):
    """Proyecta resultados con sus oráculos y fronteras, sin promocionarlos."""
    seen = set()
    results = []
    campaigns = []
    for source in definitions:
        path = source["path"]
        data = read(root, path)
        revision = data.get("source_revision") or data.get("revision")
        scope = data.get("scope") or data.get("limits") or source["scope"]
        indexed = data["cases"]
        if isinstance(indexed, list):
            indexed = index_unique(indexed)
        if source["pattern"]:
            expected = {source["pattern"] % k for k in range(source["from"], source["through"] + 1)}
        else:
            expected = {f"{family}{i:02}" for family, count in (("AS", 4), ("AT", 5), ("SK", 5))
                        for i in range(1, count + 1)}
        if set(indexed) != expected or seen & indexed.keys():
            raise ValueError(f"Campaign population changed: {path}")
        seen.update(indexed)
        sha = digest((root / path).read_bytes())
        source_bytes = (root / path).stat().st_size
        for key, result in indexed.items():
            verdict = result.get("disposition")
            if not verdict:
                bit = result.get("pass", result.get("passed"))
                if not isinstance(bit, bool):
                    raise ValueError(f"Campaign case has no explicit disposition: {key}")
                verdict = "PASS" if bit else "FAIL"
            boundary = result.get("limit") or scope
            text = result.get("oracle") or result.get("expected") or key
            observed = result.get("result") or result.get("observed") or verdict
            results.append([
                key, source["name"], f"{text} → {observed}", verdict, source["scope"],
                None, f"{path}#/cases/{key}", revision, boundary, source["scope"], None, "not_adjudicated",
            ])
            sheets["Evidence Register"]["rows"].append([
                key, key, path, sha, source_bytes, "retained_campaign", revision,
                "available", "indexed_bytes", source["scope"], path,
            ])
            edges.append([path, "EVIDENCES", key, source["scope"], path])
        campaigns.append([source["name"], len(indexed), source["scope"], path, sha, revision, scope])
    return results, campaigns


def campaign_census(root, imported):
    """Identifica resultados de otras campañas sin aglutinar RED y GREEN."""
    paths = git(root, "ls-files", "-z", "--", ".agents/workspace", "research/runs")
    artifacts = []
    for path in (item.decode() for item in paths.split(b"\0") if item):
        name = PurePosixPath(path).name.lower()
        if not (name.endswith((".json", ".log", ".csv")) and
                (re.search(r"result|execution|qualification|verify|red|green|oracle|evidence", name)
                 or path.startswith("research/runs/") and name.endswith(".log"))):
            continue
        parsed = None
        if name.endswith(".json"):
            try:
                value = read(root, path)
                parsed = next((len(value[k]) for k in ("cases", "results", "observations")
                               if isinstance(value, dict) and isinstance(value.get(k), (dict, list))), None)
            except (ValueError, UnicodeError):
                pass
        if path in imported:
            disposition = "projected_cases"
        else:
            disposition = "pending_population_and_overlap_review"
        folder = str(PurePosixPath(path).parent)
        artifacts.append([path, folder, name.split(".")[-1], parsed, disposition])
    return artifacts


def append_tables(root, sheets, units, table_rows, edges):
    """Deriva vistas adicionales de tablas y campos definidos en RST."""
    definitions = [
        ("Capabilities", "doc/analysis/capabilities.rst", r"CAP-\d+", ["Capability ID", "Capability", "Evidence"]),
        ("System Actors", "doc/analysis/actors.rst", None, ["Actor", "Observable objective", "Evidence"]),
        ("Recovered Processes", "doc/analysis/processes.rst", None, ["Process or historical range", "Observable flow", "Evidence"]),
        ("Failure Conditions", "doc/requirements/failure-conditions.rst", None, ["Condition", "Expected or observed result", "Evidence"]),
        ("Technical Dependencies", "doc/engineering/dependency-register.rst", None, ["Population", "Historical disposition", "Pending"]),
    ]
    projection = {}
    for title, path, match, headers in definitions:
        rows = []
        for i, line in table_rows(root, path):
            if len(line) != 3 or match and not re.fullmatch(match, line[0]):
                continue
            rows.append(line + [f"{path}:{i}"])
        if not match:
            rows = rows[1:]
        add(sheets, title, headers + ["Source"], rows)
        projection[title] = rows
    use_cases, use_case_by_req = [], defaultdict(list)
    explicit = {row[0] for row in sheets["Functional Requirements"]["rows"]}
    for path in sorted((root / "doc/requirements/use-cases").glob("uc-*.rst")):
        body = path.read_text(encoding="utf-8")
        key = re.search(r"^(UC-\d+) candidato", body, re.M).group(1)
        fields = dict(re.findall(r"^:([^:]+):\s*(.*?)\s*$", body, re.M))
        refs = re.findall(r"REC-\d+", fields["Trazabilidad"])
        source = path.relative_to(root).as_posix()
        use_cases.append([key, fields["Actor"], fields["Precondición"], fields["Flujo básico"],
                          fields["Alternativas y excepciones"], fields["Resultado"], join_text(refs), source])
        for ref in refs:
            if ref not in explicit:
                raise ValueError(f"Use case points to an unregistered requirement: {ref}")
            use_case_by_req[ref].append(key)
            edges.append([ref, "CONSTRAINS", key, "documented_candidate_trace", source])
    add(sheets, "Use Cases", ["Use case", "Actor", "Precondition", "Flow", "Alternatives",
                             "Observable result", "Candidate requirements", "Source"], use_cases)
    sheets["Scope"]["rows"].extend([
        ["as_is_capabilities", join_text(row[0] for row in projection["Capabilities"]), "doc/analysis/capabilities.rst"],
        ["as_is_processes", "Recorridos R01–R11 y preparación Desktop; no son asignaciones a Workers.", "doc/analysis/processes.rst"],
        ["external_authority_excluded", "Sin inferir permisos de Portal, distribución o publicación.", PORTAL],
    ])
    risk_path = "doc/project-management/risk-list.rst"
    risk_unit = next(u["id"] for u in units.values() if u["path"] == risk_path)
    for i, row in list(table_rows(root, risk_path))[1:]:
        if len(row) == 3:
            sheets["Risks"]["rows"].append([
                risk_unit, row[0], "candidate", f"{risk_path}:{i}", f"{row[1]} | {row[2]}",
            ])
    return projection, use_case_by_req


def observation_key(entry):
    """Identifica una observación por su selector registrado, no por la fuente."""
    return "NFR-OBS:" + entry["selector"]


def validate_observation_aliases(root, catalog):
    """Comprueba el texto de cada alias contra la edición que lo originó."""
    index_unique(catalog["observations"], "selector")
    aliases = index_unique(
        [row for row in catalog["observations"] if row["legacy_alias"]], "legacy_alias"
    )
    documents = {}
    for alias, row in aliases.items():
        match = re.fullmatch(r"NFR-SOURCE:(\d+)", alias)
        if not match:
            raise ValueError(f"Invalid historical alias: {alias}")
        path = row["path"]
        if path not in documents:
            documents[path] = git(root, "show", f"{catalog['baseline']}:{path}").decode().splitlines()
        line = int(match[1])
        if not (1 <= line <= len(documents[path])) or documents[path][line - 1].strip() != "* - " + row["anchor"]:
            raise ValueError(f"Historical alias does not identify its observation: {alias}")
    return aliases


def validate_requirement_partition(functional, nonfunctional, coverage):
    """Rechaza duplicados, identificadores de procedencia y coberturas ficticias."""
    def unique(rows):
        return index_unique([{"id": row[0]} for row in rows])
    primary = unique(functional)
    secondary = unique(nonfunctional)
    if primary.keys() & secondary.keys():
        raise ValueError("A requirement cannot appear in two primary views")
    for group, kind in ((functional, "functional"), (nonfunctional, "nonfunctional")):
        for row in group:
            if row[2] != kind or row[0].startswith(("XPR-KU-", "NFR-OBS:", "NFR-SOURCE:")):
                raise ValueError(f"Misclassified requirement identity: {row[0]}")
    if unique(coverage).keys() != primary.keys() | secondary.keys():
        raise ValueError("Coverage must contain exactly one row per canonical requirement")


def candidate_criteria(root, expected, source=None):
    """Exige criterios observables con ancla única para los REC existentes."""
    registered = read(root, "doc/project-management/planning/requirements/candidate-criteria.json") if source is None else source
    if set(registered) != expected:
        raise ValueError("Candidate acceptance criterion population differs")
    result = {}
    for key, entry in registered.items():
        if not entry["text"].strip():
            raise ValueError(f"Empty acceptance criterion: {key}")
        locator, _ = location(root, entry["path"], entry["anchor"])
        result[key] = entry["text"], locator
    return result


def requirements_catalog(root, catalog, units, sheets, edges):
    """Distingue identidad, tipo, criterio y estados de los requisitos."""
    validate_observation_aliases(root, catalog)
    declarations = blocks(root, PORTAL, r"NET-RQ-\d+")
    declared = index_unique(catalog["requirements"])
    if declarations.keys() != declared.keys():
        raise ValueError("Unreconciled Portal requirement family or declaration")
    allowed_attrs = set(index_unique(catalog["attributes"], "name"))
    if len(allowed_attrs) != 24:
        raise ValueError("The named BABOK NFR attribute population is incomplete")
    for family in ("requirements", "contracts", "observations"):
        for row in catalog[family]:
            if row["unit"] not in units or set(row["attributes"]) - allowed_attrs:
                raise ValueError("Unknown knowledge unit or BABOK attribute")
    statuses = ["Approval", "Authorization", "Implementation", "Qualification", "Validity",
                "Availability", "Adjudication"]
    base_status = ["not_approved", "not_granted_by_catalog", "not_adjudicated",
                   "unqualified", "candidate", "documented", "pending"]
    header = ["Identity", "Statement", "Kind", "BABOK attributes", "Criterion",
              "Authority locator", "Source revision", "Knowledge unit"] + statuses
    existing = sheets["Functional Requirements"]["rows"]
    criteria = candidate_criteria(root, {r[0] for r in existing if r[0].startswith("REC-")})
    old_coverage = sheets["Coverage Report"]["rows"]
    retained_coverage = [row for row in old_coverage if not str(row[0]).startswith("NFR-SOURCE:")]
    preserved_requirements = {}
    for key, description, status, locator in existing:
        authority = locator.rsplit(":", 1)[0]
        candidates = [u for u in units.values() if u["path"] == authority]
        if key.startswith("REC-") and len(candidates) != 1:
            if not candidates:
                raise ValueError(f"REC requirement without a source unit: {key}")
            number = int(locator.rsplit(":", 1)[1])
            candidates = [u for u in candidates if u["first"] <= number <= u["last"]]
        kid = candidates[0]["id"] if len(candidates) == 1 else None
        text, criterion_locator = criteria[key]
        sheets["References"]["rows"].append(["acceptance_criterion", key, criterion_locator])
        preserved_requirements[key] = [key, description, "functional", None, text,
            locator, current_revision(root, authority), kid,
            *base_status[:2], "not_adjudicated", "documented", *base_status[4:]]
    functional = list(preserved_requirements.values())
    nfr = []
    for key, entry in declared.items():
        statement, pointer = declarations[key]
        unit = units[entry["unit"]]
        if unit["path"] != entry["path"]:
            raise ValueError(f"Incorrect authority for {key}")
        location(root, entry["path"], entry["anchor"])
        row = [
            key, statement, entry["kind"], join_text(entry["attributes"]), entry["criterion"],
            pointer, current_revision(root, unit["path"]), unit["id"], *base_status,
        ]
        if entry["kind"] == "functional":
            functional.append(row)
        elif entry["kind"] == "nonfunctional":
            nfr.append(row)
        else:
            raise ValueError(f"Choose a primary requirement class: {key}")
        retained_coverage.append([
            key, entry["kind"], None, "portal_campaign_characterization",
            "candidate_characterization",
            "Resultado observado o candidato; no acredita conformidad ni acceso real.", pointer,
        ])
        edges.append([key, "DERIVES_FROM", unit["id"], "declared_candidate", pointer])
    add(sheets, "Functional Requirements", header, functional)
    add(sheets, "Non Functional Requirements", header, nfr,
        "Sólo requisitos cuyo tipo primario es no funcional; los atributos son asociaciones.")
    canonical = functional + nfr
    validate_requirement_partition(functional, nfr, retained_coverage)
    add(sheets, "Candidate Catalog", header, canonical)
    sheets["References"]["rows"].extend([
        "requirement_attribute", f"{row[0]} | {attribute}", row[5]
    ] for row in canonical if row[3] for attribute in row[3].split(" | "))
    add(sheets, "Observed NFR Constraints", [
        "Observation ID", "Attributed observation", "Type", "BABOK attributes", "Criterion",
        "Unit of measure", "Source", "Source revision", "Legacy line reference", "Knowledge unit",
    ], [[observation_key(entry), entry["anchor"], "observed_constraint", join_text(entry["attributes"]),
         entry["criterion"], entry["unit_of_measure"], locator, current_revision(root, entry["path"]),
         entry["legacy_alias"], entry["unit"]]
        for entry in catalog["observations"]
        for locator, _ in [location(root, entry["path"], entry["anchor"])]],
        "El selector registrado identifica la observación; XPR-KU es su procedencia.")
    sheets["Coverage Report"]["rows"] = retained_coverage
    contract_rows = []
    for entry in catalog["contracts"]:
        u = units[entry["unit"]]
        contract_rows.append(["CONTRACT-REF:" + entry["label"], u["heading"], entry["kind"],
                              join_text(entry["attributes"]), entry["criterion"], u["path"],
                              u["source_revision"], "not_adjudicated", u["id"]])
    index_unique([{"id": row[0]} for row in contract_rows])
    add(sheets, "Recovered Contracts", ["Contract reference", "Document heading", "Kind", "BABOK attributes",
         "Criterion", "Source", "Authority revision", "Adjudication", "Knowledge unit"], contract_rows)
    add(sheets, "NFR Attributes", ["Template attribute", "Applicability", "Rationale", "Source", "Template locator"],
        [[x["name"], x["status"], x["reason"], x["source"], catalog["template"]["source"]]
         for x in catalog["attributes"]])
    sheets["References"]["rows"].extend(["babok_nfr_attribute", x["name"], catalog["template"]["source"]]
                                          for x in catalog["attributes"])
    return {row[0]: row for row in sheets["Candidate Catalog"]["rows"]}


def map_traces(root, sheets, catalog, requirements, edges, cases, use_cases):
    """Separa aristas N:M comprobables de referencias contextuales abiertas."""
    evidence_by_case = defaultdict(set)
    for row in sheets["Evidence Register"]["rows"]:
        evidence_by_case[row[0]].add(row[2])
    case_ids = {row[0] for row in cases}
    for requirement, hits in catalog["individual_portal_links"].items():
        for case in hits:
            if requirement not in requirements or case not in case_ids:
                raise ValueError(f"Orphan Portal case trace: {case} -> {requirement}")
            edges.append([case, "VERIFIES", requirement, "partial_source_double",
                          f"{PORTAL}: NET-RQ-02 cita NET08-12/13"])
    context_edges = []
    for req, nums in sorted(catalog["candidate_campaign_links"].items()):
        if req not in requirements:
            raise ValueError(f"Orphan candidate cluster: {req}")
        for number in nums:
            case_id = f"E{number:02}"
            if case_id not in case_ids:
                raise ValueError(f"Missing candidate campaign member: {case_id}")
            context_edges.append([req, case_id, "group_characterization_not_individual_oracle", PORTAL])
    add(sheets, "Campaign Context Links", ["Requirement", "Case", "Basis", "Source"], context_edges,
        "La fuente relaciona poblaciones. Una mención agrupada no se convierte en VERIFIES.")
    verified_by_case, cases_by_verified = defaultdict(set), defaultdict(set)
    context_by_case, cases_by_context = defaultdict(set), defaultdict(set)
    for start, rel, end, _, source in edges:
        if rel == "VERIFIES":
            if start not in case_ids or end not in requirements:
                raise ValueError(f"Orphan verification: {start} -> {end}: {source}")
            verified_by_case[start].add(end)
            cases_by_verified[end].add(start)
    for req, case, _, _ in context_edges:
        context_by_case[case].add(req)
        cases_by_context[req].add(case)
    for case in cases:
        ids = verified_by_case[case[0]]
        case[10] = join_text(ids)
        case[11] = "linked" if ids else "context_only" if case[0] in context_by_case else "not_adjudicated"

    task_rows = {row[0]: row for row in sheets["Task Board"]["rows"]}
    pbi_ids = {row[0] for row in sheets["Product Backlog"]["rows"]}
    links = []
    for kid, ident, anchor in [("XPR-KU-00408", "XPR-TSK-ASIS-D02-03", "Propuesta de ``XPR-TSK-ASIS-D02-03``"),
                                ("XPR-KU-00421", "XPR-TSK-ASIS-R02-04", "Cualificación sintética residual R02-04")]:
        if ident not in task_rows:
            raise ValueError(f"Contract task references nonexistent task: {ident}")
        locator, _ = location(root, "doc/architecture/session-race.rst", anchor)
        pbi = task_rows[ident][2]
        if pbi not in pbi_ids:
            raise ValueError(f"Task points to nonexistent PBI: {ident}")
        links.append([kid, ident, pbi, "documented_contract_context", locator])
    authorized = {row[0] for row in sheets.get("High Level Requirements", {}).get("rows", [])
                  if row[2] == "authorized_tobe_architectural_requirement"}
    for task in task_rows.values():
        for ref in str(task[22] or "").split(" | "):
            if not ref:
                continue
            if ref in authorized:
                continue  # Se reconcilia en el suplemento TO-BE, no como candidato AS-IS.
            if ref not in requirements:
                raise ValueError(f"Task points to nonexistent requirement: {task[0]} -> {ref}")
            links.append([ref, task[0], task[2], "direct_requirement_trace", task[21]])
    add(sheets, "Task Contract Links", ["Source identity", "Task", "PBI", "Basis", "Source"], links)
    known = defaultdict(list)
    traced = defaultdict(list)
    for key, task, pbi, basis, _ in links:
        known[key].append(task)
        if basis == "direct_requirement_trace":
            traced[key].append(pbi)
    entries = []
    for req, row in requirements.items():
        confirmed = cases_by_verified[req]
        observed = cases_by_context[req]
        evidence = {path for case in confirmed for path in evidence_by_case[case]}
        if confirmed and not evidence:
            raise ValueError(f"Verification has no evidence: {req}")
        states = {c[0]: c[4] for c in sheets["Coverage Report"]["rows"]}
        entries.append([
            req, row[2], None, None, join_text(use_cases.get(req, ())), join_text(traced[req]),
            join_text(known[req]), row[5], join_text(confirmed), join_text(observed),
            join_text(evidence), states.get(req, "not_adjudicated"),
            "No se infiere una cadena por compartir tema o ruta.",
        ])
    add(sheets, "Operational RTM", [
        "Requirement", "Kind", "Goal or need", "Capability", "Use case", "PBI", "Task",
        "Authority", "Individual case links", "Contextual cases", "Verification evidence",
        "Coverage", "Boundary",
    ], entries)
    return {"new_individual_links": sum(len(x) for x in catalog["individual_portal_links"].values()),
            "contextual_campaign_links": len(context_edges),
            "documented_contract_task_links": len(links),
            "candidate_catalog_size": len(requirements)}


def compliance_and_findings(root, catalog, sheets, source_revision, live):
    """Expone controles y adjudica hallazgos sin ampliar autoridad."""
    compliance = sheets["Compliance Matrix"]["rows"]
    qg = blocks(root, LES, r"QG0[1-7]")
    if set(qg) != {f"QG0{x}" for x in range(1, 8)}:
        raise ValueError("Quality gate population differs from the source contract")
    for key, (statement, pointer) in sorted(qg.items()):
        compliance.append([key, "documented_gate_not_automatic_pass", statement, pointer])
    control_path = "doc/quality/verification-model.rst"
    compliance.extend([
        ["RST/Sphinx/PlantUML", "native_render_pending", "El render no acredita equivalencia semántica.", control_path],
        ["X02", "historical_open", "Conservar recepción, permisos y cualificación separados.", "doc/engineering/dependency-register.rst"],
        ["XPR-COORD-PROJECT-MANAGEMENT-AUDIT-0001", "in_remediation",
         "Verificar criterios y distinguir pendientes.", CONTROL],
    ])
    deliverables = sheets["Deliverables"]["rows"]
    for path, status in [(OUTPUT, "generated_projection"),
                         (REGISTRY, "registered_document_identities"),
                         (INDEX, "retained_knowledge_index"),
                         (TRACE, "documented_candidate_trace"),
                         (CONTROL, "versioned_reconciliation_source"),
                         (".agents/tools/project_management_workbook.mjs", "generator"),
                         (".agents/tools/tests/test_project_management_reconciliation.py", "validation_suite")]:
        deliverables.append([path, status, None if path == OUTPUT else current_revision(root, path), path])
    if live and (root / "doc/project-management/planning/quality/d05-direct-execution.json").is_file():
        path = "doc/project-management/planning/quality/d05-direct-execution.json"
        deliverables.append(["D05 direct execution", "local_candidate_native_not_run", current_revision(root, path), path])
    findings = [
        ("AUD-REQ-01", "implemented_preview", "REC y NET-RQ conservan sus IDs; D05 se conserva sólo si existe en la base."),
        ("AUD-REQ-02", "implemented_preview", "NFR observados se reconcilian con XPR-KU, no con el número de línea."),
        ("AUD-REQ-03", "implemented_preview", "Tipo, aprobación, autoridad y dimensiones de estado separados."),
        ("AUD-REQ-04", "partial", "Catálogo NET-RQ y familias principales incorporados. Persisten unidades sin adjudicación."),
        ("AUD-REQ-05", "no_formal_approval_evidence", "Objetivos y necesidades registrados; no se crean HLR/BR aprobados."),
        ("AUD-REQ-06", "implemented_preview", "Modelos AS-IS y frontera TO-BE visibles, sin autorización de producto."),
        ("AUD-TRACE-01", "partial", "N:M por relación; cobertura y vínculo de tareas requieren más oráculos individuales."),
        ("AUD-TRACE-02", "implemented_preview", "Evidencia histórica, portable, caracterización y restricción no se suman."),
        ("AUD-DOC-01", "pending_live_head" if not live else "implemented",
         f"Inventario desde las rutas rastreadas en el corte {source_revision}."),
        ("AUD-DOC-02", "partial", "Registro e índice conciliados por ID y preimagen; la disposición pendiente no equivale a revisión."),
        ("AUD-TEST-01", "partial", "NET08, E, M y AS/AT/SK importados; otras poblaciones censadas, sin inferir resultados."),
        ("AUD-RISK-01", "implemented_preview", "Cinco riesgos documentados conservados sin probabilidades inventadas."),
        ("AUD-COMP-01", "partial", "QG01–QG07 individualizados; los controles no se marcan PASS por proyección."),
        ("AUD-DEL-01", "partial", "Se amplía registro de productos; preservar D05 y D02/R02 desde su autoridad."),
        ("AUD-PLAN-01", "partial", "Se registra control de remediación; no se adjudican DoR/DoD por volumen."),
        ("AUD-REF-01", "implemented_preview", "24 atributos, aplicabilidad, alcance y matriz operativa explícita."),
        ("AUD-REV-01", "pending_live_head" if not live else "implemented",
         "Separar referencia de restauración, corte de auditoría y rama de entrega."),
    ]
    add(sheets, "Remediation Findings", ["Finding", "Disposition", "Verified change or limit", "Next action", "Basis"],
        [[key, status, detail, "Integrar sobre el HEAD operativo y adjudicar lo pendiente.", CONTROL]
         for key, status, detail in findings])
    for key, status, detail in findings:
        sheets["Audit Findings"]["rows"].append([
            key, "Independent audit remediation", status, detail, CONTROL,
            "Integrar y adjudicar sin confundir inventario con cierre.",
        ])


def operating_ancestor_status(root, required, revision):
    """Separa objeto no disponible, divergencia y consulta no resuelta."""
    command = ["git", "--no-replace-objects", "-C", str(root)]
    env = {**os.environ, "GIT_NO_LAZY_FETCH": "1", "GIT_ALLOW_PROTOCOL": ""}
    probe = subprocess.run(
        [*command, "cat-file", "-t", required], check=False, env=env,
        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
    )
    if probe.returncode != 0:
        return "required_object_unavailable"
    if probe.stdout.strip() != b"commit":
        return "required_object_not_commit"
    ancestor = subprocess.run(
        [*command, "merge-base", "--is-ancestor", required, revision],
        check=False, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    return {0: "verified", 1: "not_ancestor"}.get(ancestor.returncode, "check_error")


def validate_reconciliation(root, sheets, table_rows):
    """Extiende el modelo histórico sin sustituir los controles existentes."""
    from jsonschema import Draft202012Validator

    catalog = read(root, CONTROL)
    schema = read(root, "doc/project-management/planning/schemas/requirements-reconciliation.schema.json")
    Draft202012Validator(schema).validate(catalog)
    index_unique(catalog["observations"], "selector")
    index_unique(catalog["contracts"], "unit")
    from project_management_semantic_review import (
        documentary_dispositions, preserve_original_cohort, retained_campaign,
    )

    docs, knowledge, units, revision = knowledge_inventory(root, catalog)
    review_control, reviewed = documentary_dispositions(root, knowledge, units)
    cohort = preserve_original_cohort(root, knowledge)
    original_ids = {row[0] for row in cohort}
    for row in knowledge:
        row.append("original_pending_cohort" if row[0] in original_ids else "outside_original_cohort")
    required = catalog["required_live_ancestor"]
    ancestry = operating_ancestor_status(root, required, revision)
    live = ancestry == "verified"
    add(sheets, "Document Inventory", [
        "Path", "Area", "Knowledge ID", "Indexed title", "Indexed SHA-256", "Working SHA-256",
        "Index comparison", "Disposition", "Reason", "Census membership", "Census HEAD",
    ], docs)
    add(sheets, "Knowledge Unit Audit", [
        "Unit ID", "Document ID", "Source", "Heading", "Baseline revision", "Unit SHA-256",
        "Original first line", "Original last line", "Current first line", "Span relation",
        "Family", "Disposition", "Reason", "Source excerpt", "Authorization", "Implementation",
        "Qualification", "Validity", "Availability", "Management record", "Review cohort",
    ], knowledge)
    edges = sheets["Traceability Matrix"]["rows"]
    initial_count = len(edges)
    requirements = requirements_catalog(root, catalog, units, sheets, edges)
    projection, use_cases = append_tables(root, sheets, units, table_rows, edges)
    for name, explanation in [
        ("High Level Requirements", "No hay catálogo aprobado. Esta vista analiza objetivos técnicos, no les asigna IDs de requisito."),
        ("Business Requirements", "No se identificó aprobación de negocio. La necesidad es inferida, no requisito."),
    ]:
        source = "doc/business/business-requirements.rst"
        origin = "Business Drivers" if name == "High Level Requirements" else "Stakeholders"
        add(sheets, name, ["Original label", "Source analysis", "Status", "Source"],
            [[x[0], x[1], "assessment_not_approved_requirement", x[3]] for x in sheets[origin]["rows"]],
            explanation + " Autoridad: " + source)
    cases, campaigns = import_campaigns(root, catalog["campaigns"], sheets, edges)
    sheets["Test Cases"]["rows"].extend(cases)
    retained = retained_campaign(root, review_control, sheets, edges)
    retained_source = review_control["bounded_replay"]
    campaigns.append([
        retained_source["population"], retained["cases"], "retained_source_doubles",
        retained_source["result"], digest((root / retained_source["result"]).read_bytes()),
        None, "Oráculos retenidos reverificados; ninguna corrida nueva ni cualificación nativa.",
    ])
    add(sheets, "Campaign Results", ["Population", "Cases", "Boundary", "Source", "SHA-256", "Execution revision", "Limits"], campaigns)
    imports = {x["path"] for x in catalog["campaigns"]}
    imports.add(review_control["bounded_replay"]["result"])
    imports.update(row[2] for row in sheets["Evidence Register"]["rows"] if row[9] in (
        "characterization_case", "direct_execution", "historical_simulation"))
    artifacts = campaign_census(root, imports)
    add(sheets, "Campaign Source Census", ["Source", "Run directory", "Format", "Declared list size", "Disposition"], artifacts)
    metrics = map_traces(root, sheets, catalog, requirements, edges, sheets["Test Cases"]["rows"], use_cases)
    # Las coincidencias de autoridad ayudan a navegar; no se promueven a enlace causal.
    contexts = []
    for row in [*sheets["Business Drivers"]["rows"], *projection["Capabilities"]]:
        key = row[0]
        label = row[1]
        raw = row[2] if row in projection["Capabilities"] else row[1]
        for relative in re.findall(r":doc:`(/[^ `]+)`", raw):
            path = f"doc{relative}.rst"
            if (root / path).is_file():
                contexts.append([key, label, path, "source_context_not_derivation", row[3]])
    add(sheets, "Goal Capability Context", ["Goal or capability", "Description", "Shared authority",
                                          "Relation basis", "Source"], contexts)
    compliance_and_findings(root, catalog, sheets, revision, live)
    sheets["Project Information"]["rows"].extend([
        ["Audit control", catalog["control"], CONTROL],
        ["Audited source HEAD", revision, "Git HEAD"],
        ["Source cut disposition", "live_ancestor_verified" if live else "snapshot_0002_preview_only", CONTROL],
        ["Required live ancestor", catalog["required_live_ancestor"], CONTROL],
    ])
    sheets["Instructions"]["rows"].append([
        "06 · Remediación", "Consultar Knowledge Unit Audit, Operational RTM y Remediation Findings. No sumar proyecciones.",
        CONTROL,
    ])
    source_files = {row[0] for row in docs}
    new_relation_kinds = {"VERIFIES", "DERIVES_FROM", "EVIDENCES", "CONSTRAINS"}
    for a, relation, b, basis, source in edges[initial_count:]:
        if relation not in new_relation_kinds:
            raise ValueError(f"Unexpected audit relation: {relation}")
        if relation == "DERIVES_FROM" and b not in units:
            raise ValueError(f"Orphan knowledge source: {b}")
        if relation == "EVIDENCES" and not (root / a).is_file():
            raise ValueError(f"Orphan evidence file: {a}")
        if not (root / source.split(":", 1)[0]).is_file():
            raise ValueError(f"Orphan assertion authority: {source}")
    if set(index_unique(knowledge_dicts(knowledge))) != set(units):
        raise ValueError("Unexpected new knowledge unit ID")
    return {
        "source_head": revision, "operating_ancestor_present": live,
        "required_live_ancestor": required, "operating_ancestor_status": ancestry,
        "audited_paths": len(source_files), "registered_units": len(knowledge),
        "knowledge_dispositions": dict(Counter(r[11] for r in knowledge)),
        "imported_campaign_cases": len(cases) + retained["cases"],
        "retained_campaign_reverified": retained,
        "original_review_cohort_preserved": len(cohort),
        "original_review_cohort_remaining": sum("pending" in row[4] for row in cohort),
        "reviewed_documentary_this_batch": sum(row[5] == "reviewed_documentary" for row in reviewed),
        "pending_documentary_review": sum("pending" in row[11] for row in knowledge),
        "campaign_artifacts_censused": len(artifacts),
        "nfr_attributes": len(catalog["attributes"]), **metrics,
    }


def knowledge_dicts(rows):
    """Proporciona identidad para validar que la vista no repite unidades."""
    return [{"id": row[0]} for row in rows]

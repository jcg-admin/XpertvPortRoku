"""Proyecta ejecuciones completas y evita contar resultados superpuestos."""

import json
import re
from collections import Counter

import project_management_reconciliation as audit

CONTROL = "doc/project-management/planning/quality/execution-populations.json"
VERDICTS = ("PASS", "FAIL", "NOT_RUN")


def outcomes(raw):
    """Extrae el nombre y número físico de cada aserción de la bitácora."""
    rows = []
    for number, line in enumerate(raw.decode().splitlines(), 1):
        match = re.fullmatch(r"(PASS|FAIL|NOT_RUN) (.+)", line)
        if match is None:
            continue
        status, label = match.groups()
        if label.startswith("{"):
            label = json.loads(label)["label"]
        elif status == "FAIL":
            label = label.split(": ", 1)[0]
        if not label.strip():
            raise ValueError("Missing case label")
        rows.append((number, label, status))
    if len({label for _, label, _ in rows}) != len(rows):
        raise ValueError("Duplicate case label within a suite")
    return rows


def label_hash(rows):
    """Identifica la población ordenada, no sólo el total."""
    return audit.digest(json.dumps([label for _, label, _ in rows],
                                   ensure_ascii=False).encode())


def verify_suite(raw, spec):
    """Valida bytes, población, veredictos y condición del ejecutor."""
    if audit.digest(raw) != spec["sha256"]:
        raise ValueError(f"Evidence identity differs: {spec['log']}")
    members = outcomes(raw)
    if (dict(Counter(status for _, _, status in members)) != spec["counts"]
            or label_hash(members) != spec["labels_sha256"]):
        raise ValueError(f"Incomplete or changed execution population: {spec['log']}")
    if spec["brs"] and raw.decode().splitlines().count(
            f"FAILURES= {spec['counts'].get('FAIL', 0)}") != 1:
        raise ValueError(f"Missing or conflicting runner total: {spec['log']}")
    return members


def verify_campaigns(root, control):
    """Admite una sola corrida vigente por perfil y toda su evidencia congelada."""
    evidence_commit = control["evidence_commit"]
    audit.git(root, "merge-base", "--is-ancestor", evidence_commit, "HEAD")
    seen_paths, current_profiles = set(), set()
    verified = {}
    for campaign in control["campaigns"]:
        key = campaign["campaign"]
        if key in verified:
            raise ValueError(f"Duplicate campaign: {key}")
        if campaign["selection"] not in ("current", "overlap_not_additive"):
            raise ValueError(f"Invalid selection: {key}")
        if campaign["selection"] == "current":
            if campaign["profile"] in current_profiles:
                raise ValueError(f"Multiple current campaigns: {campaign['profile']}")
            current_profiles.add(campaign["profile"])
        audit.git(root, "merge-base", "--is-ancestor", campaign["revision"], evidence_commit)
        suites = audit.index_unique(campaign["suites"], "suite")
        if set(suites) != set(campaign["population_contract"]):
            raise ValueError(f"Suite inventory differs: {key}")
        entries = {}
        for suite, spec in suites.items():
            source = spec["log"]
            if source in seen_paths or not (root / spec["test_source"]).is_file():
                raise ValueError(f"Duplicate or unresolved execution source: {source}")
            seen_paths.add(source)
            raw = (root / source).read_bytes()
            if raw != audit.git(root, "show", f"{evidence_commit}:{source}"):
                raise ValueError(f"Execution evidence differs from custody: {source}")
            if "exit_status" in spec:
                value = audit.git(root, "show", f"{evidence_commit}:{spec['exit_status']}")
                if value.strip() != b"0" or (root / spec["exit_status"]).read_bytes() != value:
                    raise ValueError(f"Missing successful runner exit: {source}")
            members = verify_suite(raw, spec)
            if len(members) != campaign["population_contract"][suite]:
                raise ValueError(f"Suite denominator differs: {key}/{suite}")
            for number, label, status in members:
                entries[(suite, label)] = (number, status, spec)
        if len(entries) != campaign["total"] or not entries:
            raise ValueError(f"Invalid campaign denominator: {key}")
        verified[key] = campaign, entries
    if current_profiles != set(control["dashboard_current"]):
        raise ValueError("Missing dashboard profile")
    for campaign, _ in verified.values():
        if campaign["selection"] == "overlap_not_additive":
            for key in campaign["overlaps"]:
                if key not in verified or verified[key][0]["selection"] != "current":
                    raise ValueError("Overlap target is not a current campaign")
            if not campaign["overlaps"]:
                raise ValueError("Missing overlap declaration")
    return verified


def join(values):
    """Forma una celda con múltiples relaciones independientes."""
    return " | ".join(sorted(set(values))) or None


def assign_case_edges(root, sheets, links, by_label, targets):
    """Verifica localizadores exactos y conserva el alcance de cada relación."""
    matrix = sheets["Traceability Matrix"]["rows"]
    rtm = {row[0]: row for row in sheets["Operational RTM"]["rows"]}
    coverage = {row[0]: row for row in sheets["Coverage Report"]["rows"]}
    seen = set()
    for link in links:
        key = (link["campaign"], link["suite"], link["label"])
        case, evidence, spec = by_label[key]
        locator = link["authority"]
        source, marker = locator.split("#", 1)
        if (not source.startswith("doc/") or not marker.strip()
                or marker not in (root / source).read_text(encoding="utf-8")):
            raise ValueError(f"Unresolved documentary authority: {locator}")
        test_source = link.get("test_source", spec["test_source"])
        if link["label"] not in (root / test_source).read_text(encoding="utf-8"):
            raise ValueError(f"Unresolved individual test oracle: {key}")
        case[5] = test_source
        obligation, pbi, task = (link.get(field) for field in ("obligation", "pbi", "task"))
        if obligation and pbi not in targets["obligation"][obligation]:
            raise ValueError(f"PBI does not belong to obligation: {key}")
        if task and targets["task"][task] != pbi:
            raise ValueError(f"Task does not belong to PBI: {key}")
        if pbi and pbi not in targets["pbi"]:
            raise ValueError(f"Unknown PBI: {pbi}")
        for field, value, idx in (("obligation", obligation, 14), ("pbi", pbi, 15),
                                  ("task", task, 16), ("requirement", link.get("requirement"), 10)):
            if not value:
                continue
            edge = case[0], field, value
            if edge in seen:
                raise ValueError(f"Duplicate documentary trace: {edge}")
            seen.add(edge)
            prior = case[idx].split(" | ") if case[idx] else []
            case[idx] = join([*prior, value])
            relation = "VERIFIES" if field == "requirement" else "APPLIES_TO"
            matrix.append([case[0], relation, value, "bounded_source_assertion", locator])
            if field == "requirement":
                case[11] = "linked"
                for col, item in ((5, pbi), (6, task), (8, case[0]), (10, evidence)):
                    if item:
                        prior = rtm[value][col].split(" | ") if rtm[value][col] else []
                        rtm[value][col] = join([*prior, item])
                if coverage[value][4] in ("candidate_characterization", "candidate_no_link"):
                    coverage[value][4] = "bounded_source_assertion"
                    rtm[value][11] = "bounded_source_assertion"
                rtm[value][12] = link["bound"]
            elif case[11] != "linked":
                case[11] = "obligation_or_task_only"
    return len(seen)


def apply(root, sheets, summary):
    """Agrega poblaciones vigentes y relecturas acotadas sin promover perfiles."""
    control = audit.read(root, CONTROL)
    verified = verify_campaigns(root, control)
    evidence_commit = control["evidence_commit"]
    case_sheet = sheets["Test Cases"]
    case_sheet["headers"].extend(["Campaign", "Population", "Obligation", "Related PBI", "Related task"])
    for row in case_sheet["rows"]:
        row.extend([historical_campaign(row), "historical", None, None, None])
    by_label = {}
    for key, (campaign, entries) in verified.items():
        for (suite, label), (number, status, spec) in entries.items():
            path = spec["log"]
            identifier = f"{key}/{suite}:{number}"
            row = [identifier, campaign["profile"], label, status, suite, spec["test_source"],
                   f"{path}:{number}", campaign["revision"], campaign["bound"],
                   "observed_case", None, "not_adjudicated", key, campaign["selection"],
                   None, None, None]
            case_sheet["rows"].append(row)
            by_label[(key, suite, label)] = row, path, spec
            sheets["Evidence Register"]["rows"].append([
                identifier, f"{path}:{number}", path, spec["sha256"], (root / path).stat().st_size,
                "XPR-COORD-01", evidence_commit, "available", "indexed_bytes", "observed_case", CONTROL,
            ])
            sheets["Traceability Matrix"]["rows"].append([
                path, "EVIDENCES", identifier, "observed_case", CONTROL,
            ])
    if len({row[0] for row in case_sheet["rows"]}) != len(case_sheet["rows"]):
        raise ValueError("Duplicate result row identity")
    targets = {
        "pbi": {r[0] for r in sheets["Product Backlog"]["rows"]},
        "task": {r[0]: r[2] for r in sheets["Task Board"]["rows"]},
    }
    targets["obligation"] = {
        row["id"]: set(row["pbi_ids"]) for row in audit.read(
            root, "doc/project-management/planning/backlog/direct-obligations.json")["items"]
    }
    links = assign_case_edges(root, sheets, control["individual_links"], by_label, targets)
    current = {c["profile"]: dict(Counter(status for _, status, _ in outcomes.values()))
               for c, outcomes in verified.values() if c["selection"] == "current"}
    if current != control["dashboard_current"]:
        raise ValueError("Current dashboard totals do not match the versioned execution contract")
    summary["execution_populations"] = {
        "current": current,
        "campaigns": {key: {"assertions": len(items), "selection": c["selection"], "revision": c["revision"],
                            "overlaps": c.get("overlaps", [])} for key, (c, items) in verified.items()},
        "individual_trace_edges": links,
    }
    return verified


def historical_campaign(row):
    """Usa la ruta ya registrada como identidad de campaña histórica."""
    for locator in (row[6], row[5]):
        if locator and (m := re.search(r"/runs/([^/]+)", locator)):
            return m.group(1)
    return (row[6] or row[5] or "historical_source").split("#", 1)[0].split(":", 1)[0]

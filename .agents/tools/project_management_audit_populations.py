"""Conserva catálogos sin ejecutar y resultados dirigidos no aditivos."""

from collections import Counter
import json

import project_management_reconciliation as audit

RUN = ".agents/workspace/agent-engineering/runs/coord-workbook-audit/"
BASE = "54fca08eeeb1c4d260537e8d0d105f4fa99a2211"
KIT_SHA = "76a2249a6960a6713f92691b02b55d11e6ef2fcbab541e69df09cb4fb911f663"


def require(test, message):
    """Rechaza poblaciones incompletas, infladas o promovidas."""
    if not test:
        raise ValueError(message)


def native_catalog(root):
    """Combina etiquetas exactas, nunca equivalencia de oráculo por nombre."""
    data = audit.read(root, RUN + "native-catalog-comparison.json")
    catalog = (root / (RUN + "expected-cases.txt")).read_bytes()
    require(audit.digest(catalog) == data["candidate_catalog_sha256"]
            and data["candidate_archive_sha256"] == KIT_SHA
            and data["kit_revision_as_declared"] == "UNCOMMITTED_CANDIDATE", "Native catalog identity")
    listed = catalog.decode().splitlines()
    historic = data["historical_catalog"]
    raw = audit.git(root, "show", f"{BASE}:{historic}")
    require(audit.digest(raw) == data["historical_sha256"], "Historical catalog identity")
    cases = json.loads(raw)["cases"]
    before = {item["name"]: index for index, item in enumerate(cases)}
    rows = data["current_catalog"]
    require(len(before) == len(cases) == 113 and len(set(listed)) == len(listed) == 120
            and [r["case_label"] for r in rows] == listed
            and all(x["net48"] == "NOT_RUN" for x in cases), "Native catalog population")
    retired = set(before) - set(listed)
    require(len(retired) == 5 and len(set(listed) - set(before)) == 12
            and {r["case_label"] for r in data["historical_only"]} == retired, "Native unmatched labels")
    projected = []
    for index, row in enumerate(rows, 1):
        label = row["case_label"]
        historical = f"{historic}#/cases/{before[label]}" if label in before else None
        require(row["historical_locator"] == historical
                and row["case_locator"] == f"expected-cases.txt:{index}"
                and row["native_execution"] == "NOT_RUN"
                and row["linkage"] == ("same_exact_label_not_equivalence" if historical else "current_only_label"),
                f"Native row authority: {label}")
        projected.append(["kit_0006_candidate", label, RUN + row["case_locator"], historical,
                          row["linkage"], "NOT_RUN", None, data["kit_revision_as_declared"], KIT_SHA])
    for row in data["historical_only"]:
        label = row["case_label"]
        candidate = row["related_current_labels_not_equivalent"]
        require(set(candidate) <= set(listed) and row["native_execution"] == "NOT_RUN"
                and row["historical_locator"] == f"{historic}#/cases/{before[label]}",
                f"Historical case link: {label}")
        projected.append(["historical_only", label, None, row["historical_locator"],
                          "not_equivalent", "NOT_RUN", " | ".join(candidate), None, None])
    return projected


def directed_cases(root):
    """Confronta la evidencia individual con la revisión de custodia."""
    roku = audit.read(root, RUN + "r04-directed-cases.json")
    desktop = audit.read(root, RUN + "desktop-directed-results.json")
    require(roku["custody_revision"] == desktop["review_revision"] == BASE
            and not roku["count_toward_roku_362"] and not roku["native_execution"]
            and not roku["product_acceptance"] and desktop["population_policy"] == "excluded_from_current_totals",
            "Directed scope boundary")
    rows, paired = [], roku["cases"]
    require(len(paired) == len({row["case_id"] for row in paired}) == 20
            and Counter(row["classification"] for row in paired) ==
            {"historical_overlap": 13, "directed_range_case": 7}, "Directed Roku case inventory")
    for phase in ("red", "green"):
        record = roku["phases"][phase]
        path = record["evidence"]
        raw = audit.git(root, "show", f"{BASE}:{path}")
        require(audit.digest(raw) == record["sha256"], f"Roku directed evidence: {phase}")
        actual = json.loads(raw)
        expected = {"PASS": 17, "FAIL": 3} if phase == "red" else {"PASS": 20}
        require(len(actual) == 20 and dict(Counter(x["result"] for x in actual)) == expected,
                f"Roku directed phases: {phase}")
        for row in paired:
            observation = row[phase]
            file, index = observation["locator"].rsplit("#/", 1)
            source = actual[int(index)]
            require(path == file and [row["case_id"], observation["result"], observation["observed_accepted"],
                                     observation["expected_accepted"]] ==
                    [source["id"], source["result"], source["accepted"], source["expectedAccepted"]],
                    f"Roku directed case: {row['case_id']}")
            result = str(source["accepted"])
            rows.append(["Roku / ReadVodRange", row["case_id"], phase, source["result"], roku["profile"],
                         row["classification"], BASE, observation["locator"], record["sha256"],
                         str(source["expectedAccepted"]), result, "REC-04 (alcance acotado)",
                         "doc/requirements/functional-requirements.rst", "NOT_RUN", "excluded"])
    seen = set()
    for case in desktop["cases"]:
        identity = case["case"], case["phase"]
        require(identity not in seen and case["native"] == "NOT_RUN"
                and case["selection"] == "directed_non_additive", "Desktop directed case identity")
        seen.add(identity)
        raw = audit.git(root, "show", f"{BASE}:{case['evidence']}")
        require(audit.digest(raw) == case["evidence_sha256"]
                and raw.decode().splitlines()[case["line"] - 1] == case["observed"],
                f"Desktop directed evidence: {identity}")
        for role, path_field in (("production", "production_source"), ("harness", "harness")):
            source = audit.git(root, "show", f"{case[role + '_revision']}:{case[path_field]}")
            require(audit.digest(source) == case[role + "_sha256"], f"Desktop {role}: {identity}")
        rows.append(["Desktop / AudioMap", case["case"], case["phase"], case["result"], case["profile"],
                     "directed_non_additive", case["production_revision"],
                     f"{case['evidence']}:{case['line']}", case["evidence_sha256"], None,
                     case["observed"], case["task"], case["authority"], "NOT_RUN", "excluded"])
    require(len(seen) == 5 and Counter((x[2], x[3]) for x in rows[40:]) ==
            {("red", "FAIL"): 1, ("green", "PASS"): 4}, "Desktop directed result inventory")
    return rows


def apply(root, sheets, summary):
    """Publica las dos poblaciones sin modificar denominadores históricos."""
    native = native_catalog(root)
    directed = directed_cases(root)
    sheets["Native Kit Catalog"] = {
        "headers": ["Population", "Exact case label", "Candidate locator", "Historical locator", "Relation",
                    "Native execution", "Nearby labels (not equivalent)", "Declared revision", "Kit SHA-256"],
        "rows": native,
        "note": "120 del kit y 5 etiquetas sólo históricas; los pares son coincidencia de nombre, no equivalencia.",
    }
    sheets["Directed Results"] = {
        "headers": ["Campaign", "Case identity", "Phase", "Result", "Profile", "Role", "Source or custody revision",
                    "Evidence locator", "Evidence SHA-256", "Expected", "Observed", "Requirement or responsible task",
                    "Authority", "Native execution", "Current totals"],
        "rows": directed,
        "note": "RED y GREEN de laboratorio; no se suman a 78 Desktop ni 362 Roku vigentes.",
    }
    summary["audit_populations"] = {
        "kit_cases": sum(r[0] == "kit_0006_candidate" for r in native),
        "kit_historical_label_matches": sum(r[4] == "same_exact_label_not_equivalence" for r in native),
        "kit_executed": sum(r[0] == "kit_0006_candidate" and r[5] != "NOT_RUN" for r in native),
        "directed_phase_records": len(directed),
    }

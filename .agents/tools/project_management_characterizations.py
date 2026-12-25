"""Vincula oráculos concretos sin convertir caracterización en conformidad."""

import project_management_reconciliation as audit

CONTROL = "doc/project-management/planning/quality/bounded-case-traces.json"


def apply(root, sheets):
    """Conserva evidencia negativa e identifica otras observaciones por caso."""
    rules = audit.read(root, CONTROL)
    cases = {r[0]: r for r in sheets["Test Cases"]["rows"]}
    rtm = {r[0]: r for r in sheets["Operational RTM"]["rows"]}
    historical = rules["negative_model"]
    source = historical["path"]
    hit = [r for r in audit.read(root, source)["findings"] if r["id"] == "F04"]
    if (len(hit) != 1 or hit[0]["observed"]["status"] != 200 or
            hit[0]["observed"]["successor_survives"] is not False or
            hit[0]["expected"] != "409; successor survives"):
        raise ValueError("The F04 counterexample no longer matches the historical model")
    if "F04" in cases:
        raise ValueError("F04 already represented by another campaign")
    case = ["F04", "Python historical model", "F04", "FAIL", "Negative historical characterization",
            historical["authority"], source + "#/findings/F04", None, historical["bound"],
            "historical_negative_model", None, "characterization_only", "coord-0004", "historical",
            None, None, None, "individual_characterization", historical["authority"]]
    cases["F04"] = case
    sheets["Test Cases"]["rows"].append(case)
    file = root / source
    sheets["Evidence Register"]["rows"].append([
        "F04", "Historical model counterexample", source, audit.digest(file.read_bytes()),
        file.stat().st_size, "XPR-COORD-01", None, "available", "indexed_bytes",
        "negative_model_only", CONTROL,
    ])
    sheets["Traceability Matrix"]["rows"].append([source, "EVIDENCES", "F04", "negative_model_only", CONTROL])
    grouped = [historical, *rules["characterizations"]]
    for group in grouped:
        req = group["requirement"]
        authority = group["authority"]
        file = authority.split(":", 1)[0]
        text = (root / file).read_text(encoding="utf-8")
        if group["anchor"] not in text:
            raise ValueError(f"Bounded case authority changed: {authority}")
        for label in group["cases"]:
            case = cases[label]
            if "fixture" in group and (f'Report("{label}",' not in (root / group["fixture"]).read_text(encoding="utf-8")
                                       or group["evidence"] not in case[6]):
                raise ValueError(f"Cannot locate exact oracle or evidence: {label}")
            if "results_path" in group:
                evidence = group["results_path"]
                result = audit.read(root, evidence)["cases"][label]
                if (case[6] != f"{evidence}#/cases/{label}"
                        or result["execution"] != "complete"
                        or case[3] != result["disposition"]
                        or not result["oracle"] or not result["records"] or not result["limit"]):
                    raise ValueError(f"Historical observation not supported: {label}")
            case[11] = "characterization_only"
            case[17:19] = ["individual_characterization", authority]
            sheets["Traceability Matrix"]["rows"].append([
                label, "CHARACTERIZES", req, group["bound"], authority,
            ])
            prior = (rtm[req][9] or "").split(" | ")
            rtm[req][9] = " | ".join(sorted(set([*(v for v in prior if v), label])))
    return sum(len(r["cases"]) for r in grouped)

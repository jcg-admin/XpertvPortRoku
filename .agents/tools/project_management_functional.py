"""Proyecta evidencia local por revisión, sin convertirla en prueba física."""

from collections import Counter
import json
from pathlib import Path

import functional_coverage_audit as coverage
import project_management_reconciliation as audit
from project_management_populations import outcomes

CONTROL = (".agents/workspace/product-characterization/runs/"
           "coord-functional-recheck/functional-recheck.json")


def checked(root, entry):
    """Coteja el artefacto aun cuando cambie el nombre del informe."""
    raw = (root / entry["path"]).read_bytes()
    if len(raw) != entry["bytes"] or audit.digest(raw) != entry["sha256"]:
        raise ValueError(f"Changed functional evidence: {entry['path']}")
    return raw


def directed_rows(root, phase, duration):
    """Extrae observaciones; una salida cero no acredita éxito del intérprete."""
    payload = checked(root, phase["input"])
    text = payload.decode()
    fmt = phase["format"]
    if fmt == "jsonl":
        for index, line in enumerate(text.splitlines(), 1):
            row = json.loads(line)
            passed = row["exit"] == 0 and not row["stderr"] and row["observed"] == [row["expected"]]
            if row["pass"] is not passed:
                raise ValueError("CAT result does not match its oracle")
            yield index, row["case"], "PASS" if passed else "FAIL", row["expected"], row["observed"]
    elif fmt == "duration":
        if text.splitlines() != duration["lines"]:
            raise ValueError("Incomplete duration evidence")
        for index, line in enumerate(text.splitlines(), 1):
            yield index, line.split("|")[0], "PASS", line, line
    else:
        parsed = outcomes(payload)
        if not parsed:
            raise ValueError("Missing directed result")
        if fmt == "brs":
            failed = sum(status == "FAIL" for _, _, status in parsed)
            if text.splitlines()[-1] != f"FAILURES= {failed}":
                raise ValueError("Incomplete directed execution")
        for index, label, status in parsed:
            observed = text.splitlines()[index - 1]
            yield index, label, status, "Oráculo del caso", observed


def apply(root: Path, sheets, summary):
    """Conserva poblaciones y asigna la comprobación reciente de Roku a su revisión."""
    receipt = audit.read(root, CONTROL)
    revision = receipt["source_revision"]
    audit.git(root, "merge-base", "--is-ancestor", revision, "HEAD")
    if (not receipt["campaign_unchanged"] or receipt["instrumentation_counted"]
            or receipt["directed_counted_in_current"]
            or receipt["roku_physical"] != receipt["windows_native_new"] or receipt["roku_physical"] != "NOT_RUN"
            or checked(root, receipt["compile"]["exit"]).strip() != b"0"):
        raise ValueError("Incorrect local functional campaign scope")
    checked(root, receipt["compile"]["log"])
    for name in ("brs_lock", "bsc_lock"):
        checked(root, receipt["runtime"][name])
    traces = {suite: json.loads(checked(root, item)) for suite, item in receipt["instrumentation"].items()}
    source_census = json.loads(checked(root, receipt["source_census"]))
    if source_census != coverage.census(root, revision, traces):
        raise ValueError("Functional source census and trace do not reconcile")
    for source in source_census["production_sources"]:
        if audit.digest((root / source["path"]).read_bytes()) != source["sha256"]:
            raise ValueError(f"Current product source differs from tested tree: {source['path']}")
    by_suite = {}
    for row in sheets["Test Cases"]["rows"]:
        if row[13] == "current" and row[1] == "Roku local vigente":
            suite = Path(row[6].rsplit(":", 1)[0]).stem
            by_suite.setdefault(suite, []).append(row)
    if by_suite.keys() != receipt["regression"].keys() or by_suite.keys() != traces.keys():
        raise ValueError("Unexpected regression suite population")
    count = 0
    for suite, rows in by_suite.items():
        spec = receipt["regression"][suite]
        raw = checked(root, spec["log"])
        observed = outcomes(raw)
        if (len(observed) != spec["cases"] or len(observed) != len(rows)
                or checked(root, spec["exit"]).strip() != b"0"
                or raw.decode().splitlines().count("FAILURES= 0") != 1):
            raise ValueError(f"Incomplete Roku recheck: {suite}")
        rows.sort(key=lambda row: int(row[6].rsplit(":", 1)[1]))
        for row, (line, label, status) in zip(rows, observed, strict=True):
            if row[2] != label or row[3] != status or status != "PASS":
                raise ValueError(f"Roku regression result differs: {row[0]}")
            row[-2:] = [revision, f"{spec['log']['path']}:{line}"]
            count += 1
    if count != 362:
        raise ValueError("Known campaign not conserved")
    duration = json.loads(checked(root, receipt["duration_scope"]))
    identity = set()
    buckets = Counter()
    directed = sheets["Directed Results"]["rows"]
    authorities = Counter()
    for phase in receipt["directed_phases"]:
        if phase["class"] not in {"unit_with_doubles", "integration_with_doubles"}:
            raise ValueError("Unknown directed test scope")
        audit.git(root, "merge-base", "--is-ancestor", phase["source_revision"], "HEAD")
        data = phase["input"]
        for number, case, status, expected, observed in directed_rows(root, phase, duration):
            key = phase["label"], phase["phase"], case
            if key in identity:
                raise ValueError("Duplicate directed test identity")
            identity.add(key)
            buckets[phase["class"], phase["phase"], status] += 1
            authorities[phase["label"], phase["phase"], status] += 1
            directed.append([phase["label"], case, phase["phase"], status, phase["class"],
                             "directed_nonadditive", phase["source_revision"],
                             f"{data['path']}:{number}", data["sha256"],
                             str(expected), str(observed), phase["scope_owner"], CONTROL,
                             "NOT_RUN", "excluded"])
        sheets["Evidence Register"]["rows"].append([
            phase["scope_owner"], phase["label"], data["path"], data["sha256"], data["bytes"],
            "XPR-COORD-01", phase["source_revision"], "available", "verified_local_scope",
            phase["class"], CONTROL,
        ])
        sheets["Traceability Matrix"]["rows"].append([
            data["path"], "EXERCISES_SCOPE", phase["scope_owner"], phase["class"], CONTROL,
        ])
    minimum = {
        ("HEVC gate","red","FAIL"): 5, ("HEVC gate","green","PASS"): 21,
        ("Bridge explicit preference","red","FAIL"): 3, ("Bridge explicit preference","green","PASS"): 12,
        ("VOD and preference composition","red","FAIL"): 4, ("VOD and preference composition","green","PASS"): 14,
        ("Live categories envelope","red","FAIL"): 3, ("Live categories envelope","green","PASS"): 7,
        ("Live startup provider","red","FAIL"): 1, ("Live startup provider","green","PASS"): 4,
        ("Live categories members","red","FAIL"): 3, ("Live categories members","green","PASS"): 4,
        ("Bridge settings save","red","FAIL"): 5, ("Bridge settings save","green","PASS"): 13,
        ("HLS and SRT variant substitution","characterization","PASS"): 12,
        ("VOD duration production flow","characterization","PASS"): 6,
        ("D05 mixed journal sweep","characterization","PASS"): 4,
    }
    if any(authorities[key] != value for key, value in minimum.items()) or any(
            phase != "red" and status != "PASS" for _, phase, status in authorities):
        raise ValueError("Functional recheck does not meet its recorded oracle")
    mutation = receipt["d05_mutation"]
    checked(root, mutation["log"])
    if checked(root, mutation["exit"]).strip() == b"0" or mutation["is_product_defect"]:
        raise ValueError("D05 mutation is an oracle control, not a product failure")
    duration_log = next(p["input"]["path"] for p in receipt["directed_phases"] if p["format"] == "duration")
    req = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == "REC-04")
    req[10] = " | ".join(filter(None, [req[10], f"{duration_log}:2 (ETag contradictorio, con doble)"]))
    sheets["Traceability Matrix"]["rows"].append([
        duration_log, "EXERCISES_SCOPE", "REC-04", "contradictory_etag_local_no_publish", CONTROL,
    ])
    summary["audit_populations"]["directed_phase_records"] = len(directed)
    summary["functional_recheck"] = {
        "revision": revision, "roku_regression_pass": count, "additional_campaign_cases": 0,
        "directed_phases": {"/".join(key): n for key, n in sorted(buckets.items())},
        "files": source_census["file_counts"], "brs_declarations": source_census["brs_declarations"],
        "brs_observed": source_census["brs_declarations_hit_by_regression"],
        "roku_physical": "NOT_RUN", "windows_native_new": "NOT_RUN",
    }

"""Proyecta evidencia local por revisión, sin convertirla en prueba física."""

from collections import Counter
from project_management_source_paths import app_relative, current_path

import json
from pathlib import Path

import functional_coverage_audit as coverage
import project_management_reconciliation as audit
from project_management_roku_native import C06_ALIASES, checked_component_aliases
from project_management_populations import outcomes

CONTROL = (".agents/workspace/product-characterization/runs/"
           "coord-autonomy-network/functional-recheck.json")
CURRENT = (".agents/workspace/product-characterization/runs/"
           "coord-roku-live-window/current-recheck.json")


PRODUCT_IDENTITY = (".agents/workspace/product-characterization/runs/"
                    "coord-roku-product-identity/profile.json")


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
    checked(root, receipt["prior_evidence"])
    current = audit.read(root, CURRENT)
    historical_revision = receipt["source_revision"]
    if (current["supersedes_functional_source"] != historical_revision
            or set(current) != {"supersedes_functional_source", "source_revision",
                               "source_census", "compile", "regression", "instrumentation", "loopback"}):
        raise ValueError("Incorrect superseding Roku regression receipt")
    audit.git(root, "merge-base", "--is-ancestor", historical_revision, current["source_revision"])
    receipt.update({key: value for key, value in current.items() if key != "supersedes_functional_source"})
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
    moves = [(new, old, xml) for new, old, xml, rev in checked_component_aliases(
        root, audit.read(root, C06_ALIASES)) if rev]
    aliases = {old: new for new, old, _ in moves}
    consumers = {xml: (new, old) for new, old, xml in moves}
    identity = audit.read(root, PRODUCT_IDENTITY)
    display_only = identity["checkout"]["identity_sources"]
    for source in source_census["production_sources"]:
        original = source["path"]
        current_locator = aliases.get(original, original)
        if original in aliases and current_path(root, original).exists():
            raise ValueError(f"Ambiguous current source path: {original}")
        actual = current_path(root, current_locator).read_bytes()
        if original in consumers:
            new, old = consumers[original]
            target = ("pkg:/" + app_relative(new)).encode()
            previous = ("pkg:/" + app_relative(old)).encode()
            if actual.count(target) != 1 or previous in actual:
                raise ValueError(f"Unverified current script reference: {original}")
            actual = actual.replace(target, previous)
        observed = audit.digest(actual)
        allowed = display_only.get(app_relative(original), {})
        expected = source["sha256"]
        if observed != expected and not (allowed.get("before") == expected and allowed.get("after") == observed):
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
        ("VOD compatible variant prompt","red","FAIL"): 2,
        ("VOD compatible variant prompt","green","PASS"): 8,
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
    hybrid_readiness(root, sheets, summary, receipt, directed)
    summary["audit_populations"]["directed_phase_records"] = len(directed)
    summary["functional_recheck"] = {
        "revision": revision, "roku_regression_pass": count, "additional_campaign_cases": 0,
        "directed_phases": {"/".join(key): n for key, n in sorted(buckets.items())},
        "files": source_census["file_counts"], "brs_declarations": source_census["brs_declarations"],
        "brs_observed": source_census["brs_declarations_hit_by_regression"],
        "roku_physical": "NOT_RUN", "windows_native_new": "NOT_RUN",
    }


def hybrid_readiness(root, sheets, summary, receipt, directed):
    """Mantiene las integraciones reales locales y las entregas nativas en ámbitos distintos."""
    inherited_revision = receipt["hybrid_scope_revision"]
    audit.git(root, "merge-base", "--is-ancestor", inherited_revision, "HEAD")
    scope = receipt["loopback"]
    hls_revision = receipt["source_revision"]
    report = json.loads(checked(root, scope))
    request_paths = ["/one.m3u8", "/two.m3u8", "/derived.m3u8",
                     "/seg00.ts", "/seg01.ts", "/seg02.ts", "/seg03.ts"]
    if (report["requests"] != [[path, "127.0.0.1", 200] for path in request_paths]
            or report["decoded_segments"] != 4 or report["brs_assertions"] != 7
            or report["source_sha256"] != audit.digest(
                current_path(root, "XuperTV Roku vmanguangua fixed/components/Tasks/manifest_proxy.brs").read_bytes())):
        raise ValueError("HLS local integration evidence differs")
    path = scope["path"]
    owner = "XPR-TSK-ASIS-C06-01"
    directed.append(["HLS loopback", "ordered_manifest_delivery", "characterization", "PASS",
                     "http_loopback_integration", "directed_nonadditive", hls_revision,
                     path, scope["sha256"], "7 HTTP 200; 4 synthetic TS",
                     "7 HTTP 200 on loopback; four decoded TS; seven BRS oracles",
                     owner, CURRENT, "NOT_RUN", "excluded"])
    sheets["Evidence Register"]["rows"].append([
        owner, "HLS loopback", path, scope["sha256"], scope["bytes"], "XPR-COORD-01",
        hls_revision, "available", "verified_local_scope", "http_loopback_integration", CURRENT,
    ])
    sheets["Traceability Matrix"]["rows"].append([path, "EXERCISES_SCOPE", owner, "http_loopback_integration", CURRENT])
    portal_scope = receipt["portal_loopback"]
    portal = json.loads(checked(root, portal_scope))
    expected = [("/columns/reject", 403), ("/columns/malformed", 200), ("/columns/valid", 200)]
    if ([(r["path"], r["status"]) for r in portal["requests"]] != expected
            or any(r["ip"] != "127.0.0.1" for r in portal["requests"])
            or portal["requests"][0]["sha256"] != portal["requests"][2]["sha256"]
            or portal["pass_count"] != len(portal["cases"]) or portal["pass_count"] != 10 or portal["fail_count"]
            or len({case["label"] for case in portal["cases"]}) != 10
            or any(case["actual"] != case["expected"] for case in portal["cases"])
            or set(portal["sources_sha256"]) != {"source/a7f19.brs", "components/17c82.brs"}
            or any(audit.digest(current_path(root, "XuperTV Roku vmanguangua fixed/" + path).read_bytes()) != digest
                   for path, digest in portal["sources_sha256"].items())):
        raise ValueError("Portal loopback production evidence differs")
    path = portal_scope["path"]
    portal_owner = "XPR-PBI-ASIS-C02"
    directed.append(["Portal catalogue loopback", "http_status_and_current_node", "characterization", "PASS",
                     "http_loopback_integration", "directed_nonadditive", inherited_revision,
                     path, portal_scope["sha256"], "403 valid-shaped, 200 malformed, 200 valid",
                     "Three loopback requests; current catalogue and ten callback oracles",
                     portal_owner, CONTROL, "NOT_RUN", "excluded"])
    sheets["Evidence Register"]["rows"].append([
        portal_owner, "Portal and catalogue loopback", path, portal_scope["sha256"], portal_scope["bytes"],
        "XPR-COORD-01", inherited_revision, "available", "verified_local_scope",
        "http_loopback_integration", CONTROL,
    ])
    sheets["Traceability Matrix"]["rows"].append([
        path, "EXERCISES_SCOPE", portal_owner, "http_loopback_no_renewal_or_native_transport", CONTROL,
    ])
    probes = checked(root, receipt["permanent_probes"]).decode().splitlines()
    if (sum(line.startswith("PASS ") for line in probes) != 12
            or probes.count("FAILURES= 0") != 2 or any(line.startswith("FAIL ") for line in probes)):
        raise ValueError("Permanent suite is not verified")
    native = receipt["native_kits"]
    audit.git(root, "merge-base", "--is-ancestor", native["source_revision"], "HEAD")
    if set(native["kits"]) != {"windows_d05", "roku_lan"}:
        raise ValueError("Unexpected native qualification scopes")
    readiness = {}
    for name, kit in native["kits"].items():
        proof = kit["proof"]
        checked(root, proof)
        expected_cases = ({"acl_denial", "abrupt_child_reopen"} if name == "windows_d05" else
                          {"ROKU-LAN-HLS-VIDEO", "ROKU-LAN-HLS-AV", "ROKU-LAN-TS-AV", "ROKU-LAN-SUBRIP"})
        if (set(kit["cases"]) != expected_cases or kit["execution"] != "NOT_RUN"
                or not kit["custody_verified"] or not kit["library_file_id"].startswith("libfile_")
                or not (len(kit["sha256"]) == 64 and kit["bytes"] > 0)):
            raise ValueError(f"Preparation is not a native result: {name}")
        archive = f"Library:{kit['library_file_id']}"
        sheets["Evidence Register"]["rows"].append([
            kit["owner"], kit["archive"], archive, kit["sha256"], kit["bytes"],
            "XPR-COORD-01", native["source_revision"], "available", "custody_verified",
            "prepared_native_not_run", CONTROL,
        ])
        sheets["Traceability Matrix"]["rows"].append([
            archive, "EVIDENCES", kit["owner"], "prepared_native_not_run", CONTROL,
        ])
        readiness[name] = {"prepared": len(expected_cases), "executed": 0, "archive": kit["archive"]}
    summary["hybrid_readiness"] = {"local_http_integrations": 2, "kits": readiness, "permanent_pass": 12}

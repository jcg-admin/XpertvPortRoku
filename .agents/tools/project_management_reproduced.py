"""Admite la evidencia de la continuidad reproducida sin sustituir la original."""

import json
import subprocess

import project_management_reconciliation as audit

CONTROL = "doc/project-management/planning/quality/reproduced-coordination.json"


def result_in_log(content, case):
    """Exige un único veredicto observable por el nombre original del caso."""
    matches = []
    for line in content.splitlines():
        result, _, payload = line.partition(" ")
        if result not in ("PASS", "FAIL"):
            continue
        if payload.startswith("{"):
            label = json.loads(payload)["label"]
        else:
            label = payload.split(": ", 1)[0]
        if label == case:
            matches.append(result)
    if len(matches) != 1:
        raise ValueError(f"Expected one observed result: {case}")
    return matches[0]


def append_followup_cases(root, sheets, entry, evidence):
    """Proyecta pruebas concretas sin sumarlas al histórico ni al catálogo."""
    for record in entry.get("cases", []):
        label = record["label"]
        if any(r[0] == label for r in sheets["Test Cases"]["rows"]):
            raise ValueError(f"Duplicate follow-up case: {label}")
        item = evidence[record["evidence"]]
        path = root / record["evidence"]
        revision = item.get("revision", entry["revision"])
        source = record["source"]
        if not (root / source).is_file():
            raise ValueError(f"Unknown test source: {source}")
        if record["result"] == "NOT_RUN":
            report = json.loads(path.read_bytes())["net48"]
            if (report["windows_ntfs"] != "NOT_RUN"
                    or label not in report["windows_selection_cases"]):
                raise ValueError(f"No native pending decision: {label}")
            scope = "compiled_not_executed"
            execution = None
        else:
            if result_in_log(path.read_text(encoding="utf-8"), label) != record["result"]:
                raise ValueError(f"Follow-up case result differs: {label}")
            scope = "local_replay"
            execution = revision
        sheets["Test Cases"]["rows"].append([
            label, record["profile"], label, record["result"], scope, source,
            record["evidence"], execution, record["limit"], "coordination_followup",
            None, "obligation_only",
        ])
        sheets["Evidence Register"]["rows"].append([
            label, path.name, record["evidence"], item["sha256"], path.stat().st_size,
            "XPR-COORD-01", revision, "available", "indexed_bytes", scope, CONTROL,
        ])
        sheets["Traceability Matrix"]["rows"].append([
            record["evidence"], "EVIDENCES", label, scope, CONTROL,
        ])



def apply_reproduced_evidence(root, sheets, summary):
    """Concilia estados y procedencia sólo si pasan el corte Git y los hashes."""
    if not (root / CONTROL).is_file():
        return
    control = audit.read(root, CONTROL)
    if control["genealogy"] != "reproduced_not_recovered":
        raise ValueError("Unexpected continuity disposition")
    obligations = {item[0]: item for item in sheets["Action Register"]["rows"]}
    deliveries = sheets["Deliverables"]["rows"]
    checks = sheets["Compliance Matrix"]["rows"]
    for entry in control["verified"]:
        obligation = obligations[entry["obligation"]]
        if obligation[3] != "qualification":
            raise ValueError("Replay must not imply acceptance")
        subprocess.run(
            ["git", "-C", str(root), "merge-base", "--is-ancestor", entry["revision"], "HEAD"],
            check=True, capture_output=True,
        )
        evidence = audit.index_unique(entry["evidence"], "path")
        for item in entry["evidence"]:
            source = root / item["path"]
            revision = item.get("revision", entry["revision"])
            audit.git(root, "merge-base", "--is-ancestor", revision, "HEAD")
            frozen = subprocess.check_output(
                ["git", "-C", str(root), "show", f"{revision}:{item['path']}"],
            )
            if (audit.digest(source.read_bytes()) != item["sha256"]
                    or audit.digest(frozen) != item["sha256"]):
                raise ValueError(f"Reproduction evidence identity differs: {source.name}")
            sheets["Evidence Register"]["rows"].append([
                entry["obligation"], source.name, item["path"], item["sha256"],
                source.stat().st_size, "XPR-COORD-01", revision,
                "available", "indexed_bytes", "direct_reproduction", CONTROL,
            ])
            sheets["Traceability Matrix"]["rows"].append([
                item["path"], "EVIDENCES", entry["obligation"], "direct_reproduction", CONTROL,
            ])
        append_followup_cases(root, sheets, entry, evidence)
        deliveries.append([
            entry["obligation"], entry["disposition"], entry.get("latest", entry["revision"]), CONTROL,
        ])
        checks.append([entry["obligation"], "verified_local_native_pending", entry["bound"], CONTROL])
        sheets["Project Information"]["rows"].append([
            entry["obligation"], entry["bound"], CONTROL,
        ])
    d05 = next(entry for entry in control["verified"] if entry["obligation"] == "XPR-COORD-OBL-D05")
    for finding in sheets["Audit Findings"]["rows"]:
        if finding[0] == "D05":
            finding[2:] = [
                "resolved_portable_native_pending",
                d05["bound"],
                CONTROL, "Cualificar operación, reintento y recuperación nativos en Windows/NTFS.",
            ]
    sheets["Project Information"]["rows"].append([
        "Technical lineage", "reproduced_not_recovered; working workbook remains authoritative", CONTROL
    ])
    summary["technical_reproduction"] = control

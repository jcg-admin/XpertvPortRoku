"""Admite la evidencia de la continuidad reproducida sin sustituir la original."""

import subprocess

import project_management_reconciliation as audit

CONTROL = "doc/project-management/planning/quality/reproduced-coordination.json"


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
        for item in entry["evidence"]:
            source = root / item["path"]
            if audit.digest(source.read_bytes()) != item["sha256"]:
                raise ValueError(f"Reproduction evidence identity differs: {source.name}")
            sheets["Evidence Register"]["rows"].append([
                entry["obligation"], source.name, item["path"], item["sha256"],
                source.stat().st_size, "XPR-COORD-01", entry["revision"],
                "available", "indexed_bytes", "direct_reproduction", CONTROL,
            ])
            sheets["Traceability Matrix"]["rows"].append([
                item["path"], "EVIDENCES", entry["obligation"], "direct_reproduction", CONTROL,
            ])
        deliveries.append([entry["obligation"], entry["disposition"], entry["revision"], CONTROL])
        checks.append([entry["obligation"], "verified_local_native_pending", entry["bound"], CONTROL])
        sheets["Project Information"]["rows"].append([
            entry["obligation"], entry["bound"], CONTROL,
        ])
    for finding in sheets["Audit Findings"]["rows"]:
        if finding[0] == "D05":
            finding[2:] = [
                "resolved_portable_native_pending",
                "Nueva evidencia: 70 PASS/1 FAIL antes y 75 PASS/0 FAIL después.",
                CONTROL, "Cualificar operación, reintento y recuperación nativos en Windows/NTFS.",
            ]
    sheets["Project Information"]["rows"].append([
        "Technical lineage", "reproduced_not_recovered; working workbook remains authoritative", CONTROL
    ])
    summary["technical_reproduction"] = control

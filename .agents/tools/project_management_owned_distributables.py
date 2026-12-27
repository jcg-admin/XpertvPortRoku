"""Registra la independencia de los insumos sin convertirla en cualificación."""

import re
from pathlib import Path

import project_management_reconciliation as audit


EVIDENCE = ".agents/workspace/build-engineering/runs/coord-own-distribution-cut/preflight.json"
NAMES = {"XuperTV-Instalador.exe", "XuperTV-Puente-PC.exe",
         "XuperTV-v3-fixed.zip", "XuperTV-vManguangua-fixed.zip"}


def validate(root, proof):
    """Admite una preparación parcial y referencias históricas intactas."""
    audit.git(root, "merge-base", "--is-ancestor", proof["baseline"], proof["revision"])
    audit.git(root, "merge-base", "--is-ancestor", proof["revision"], "HEAD")
    if (set(proof["original_git_blobs"]) != NAMES or proof["original_checkout_absence"] is not True
            or proof["quality_gate"] != "ENFORCED" or proof["roku"]["stage"] != "BLOCKED"
            or proof["desktop"]["compiled"] is not False or proof["desktop"]["pe_outputs"] != "NOT_RUN"
            or proof["physical"] != "NOT_RUN"
            or any(proof[field] is not False for field in ("distributables_generated",
                   "external_network", "protected_build_paths_changed"))):
        raise ValueError("Distribución propia: alcance o custodia no admisible")
    for name, blob in proof["original_git_blobs"].items():
        for rev in (proof["baseline"], proof["revision"]):
            if audit.git(root, "rev-parse", f"{rev}:{name}").decode().strip() != blob:
                raise ValueError("Referencia histórica distinta")
    log = (root / Path(EVIDENCE).parent / "without-originals.log").read_bytes()
    grouped = re.findall(rb"(?m)^Ran ([0-9]+) tests? in ", log)
    if (audit.digest(log) != proof["checks_log_sha256"]
            or sum(map(int, grouped)) != proof["focused_checks"] or log.splitlines().count(b"OK") != len(grouped)
            or proof["focused_checks"] <= 0):
        raise ValueError("Cantidad de controles de infraestructura no conciliada")


def apply(root, sheets, summary, key, task_key):
    if not (root / EVIDENCE).is_file():
        return
    proof = audit.read(root, EVIDENCE)
    validate(root, proof)
    note = (" Preparación sin originales: inventarios propios y 31 controles locales. "
            "Roku-only detiene staging en MainScene por un constructor excluido; "
            "Bridge e Installer sin construcción ni admisión de PE. Quality Gate vigente.")
    row = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == key)
    row[10] += " | " + EVIDENCE
    row[12] += note
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == task_key)
    task[19] += note
    task[20] += " | " + EVIDENCE
    sheets["Traceability Matrix"]["rows"].append(
        [EVIDENCE, "EXERCISES_SCOPE", key, "own_distribution_preflight_not_qualification", EVIDENCE])
    summary["own_distribution_preflight"] = {
        "checks": proof["focused_checks"], "roku_stage": proof["roku"]["stage"],
        "desktop_output": proof["desktop"]["pe_outputs"], "package_generated": False}

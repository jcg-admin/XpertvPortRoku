"""Registra la independencia de los insumos sin convertirla en cualificación."""

import re
from pathlib import Path, PurePosixPath

import project_management_reconciliation as audit
from project_management_source_paths import DESKTOP_TRANSITION_RECEIPT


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


def verify_root_retirement(root):
    """Valida retiro de rutas y preservación de Git, no sustitución de producto."""
    result = audit.read(root, DESKTOP_TRANSITION_RECEIPT)
    base = result["base_commit"]
    tested = result["tested_source_revision"]
    audit.git(root, "merge-base", "--is-ancestor", base, tested)
    audit.git(root, "merge-base", "--is-ancestor", tested, "HEAD")
    if (result["authority"] != "Dirección"
            or result["scope"] != "local_legacy_root_removal_not_functional_replacement"
            or set(result["originals"]) != NAMES):
        raise ValueError("Unverified legacy retirement scope")
    for name, witness in result["originals"].items():
        content = audit.git(root, "show", f"{base}:{name}")
        mode = audit.git(root, "rev-parse", f"{base}:{name}").decode().strip()
        if ((root / name).exists() or (root / name).is_symlink()
                or audit.git(root, "ls-tree", "HEAD", "--", name)
                or witness != {"git_blob": mode, "size_bytes": len(content),
                               "sha256": audit.digest(content)}):
            raise ValueError(f"Unverified legacy path retirement: {name}")
    folder = PurePosixPath(DESKTOP_TRANSITION_RECEIPT).parent
    if set(result["evidence"]) != {"without-originals.log", "roku-source-preparation.json"}:
        raise ValueError("Unknown retirement evidence")
    for path, digest in result["evidence"].items():
        if audit.digest((root / folder / path).read_bytes()) != digest:
            raise ValueError(f"Retirement evidence differs: {path}")
    checks = result["checkout_without_originals"]
    logs = (root / folder / "without-originals.log").read_text().splitlines()
    totals = [int(m.group(1)) for line in logs if (m := re.fullmatch(r"Ran ([0-9]+) tests? in .+", line))]
    stage = audit.read(root, str(folder / "roku-source-preparation.json"))
    if (checks != {"checks": sum(totals), "roku_source_members": len(stage["files"]),
                   "desktop_plan": "PASS", "package_generated": False}
            or not totals or logs.count("OK") != len(totals)
            or stage["source_revision"] != tested or stage["package_generated"] is not False):
        raise ValueError("Retirement checks do not match their receipt")
    return checks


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
    if (root / DESKTOP_TRANSITION_RECEIPT).is_file():
        retirement = verify_root_retirement(root)
        message = (" Retirados cuatro localizadores raíz; preflight sin originales y "
                   "objetos Git comprobados. No acredita la sustitución funcional.")
        row[10] += " | " + DESKTOP_TRANSITION_RECEIPT
        row[12] += message
        task[19] += message
        task[20] += " | " + DESKTOP_TRANSITION_RECEIPT
        sheets["Traceability Matrix"]["rows"].append(
            [DESKTOP_TRANSITION_RECEIPT, "EXERCISES_SCOPE", key,
             "legacy_root_retirement_not_product_qualification", DESKTOP_TRANSITION_RECEIPT])
        summary["legacy_root_retirement"] = {
            "removed": len(NAMES), "checks": retirement["checks"], "functional_replacement": "NOT_RUN"}
    summary["own_distribution_preflight"] = {
        "checks": proof["focused_checks"], "roku_stage": proof["roku"]["stage"],
        "desktop_output": proof["desktop"]["pe_outputs"], "package_generated": False}

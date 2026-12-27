"""Presenta la evidencia histórica sin calificar las fuentes sucesoras."""

from collections import Counter
import json
from pathlib import Path

import project_management_reconciliation as audit
from project_management_populations import outcomes

ROOT = ".agents/workspace/agent-engineering/runs/coord-post-milestone/product/"
RECEIPT = ROOT + "independent-product-regression.json"
REVISION = "b010ee7ab999ccb9a661de00bf87150fc0b9e497"


def committed_evidence(root, path):
    """Lee el original y rechaza cambios a su copia activa."""
    data = (root / path).read_bytes()
    if data != audit.git(root, "show", f"{REVISION}:{path}"):
        raise ValueError(f"Replay evidence differs from its committed bytes: {path}")
    return data


def historical_attestation(root):
    """Valida sólo el corte recibido; no compara ni acredita su sucesor."""
    audit.git(root, "merge-base", "--is-ancestor", REVISION, "HEAD")
    receipt_bytes = committed_evidence(root, RECEIPT)
    receipt = json.loads(receipt_bytes)
    sources = {path: audit.digest(audit.git(root, "show", f"{REVISION}:{path}"))
               for path in receipt["changed_paths"]}
    return receipt, sources


def apply(root, sheets, summary):
    """Proyecta el resultado histórico sin atribuirlo al árbol actual."""
    receipt, sources = historical_attestation(root)
    records = sheets["Test Cases"]
    records["headers"].extend(["Latest checked revision", "Latest checked result"])
    records["note"] = (records.get("note", "") + " El replay de producto acredita sólo "
                       "la revisión y los insumos de su recibo histórico. Las fuentes "
                       "sucesoras no heredan la ejecución.")
    cases = records["rows"]
    if any(len(r) != len(records["headers"]) - 2 for r in cases):
        raise ValueError("Unexpected replay projection columns")
    suite_counts = receipt["roku"]["preserved_legacy_cases"]
    suite_groups = {}
    for case in cases:
        case.extend([None, None])
        if case[13] != "current":
            continue
        old_file = case[6].rsplit(":", 1)[0]
        name = Path(old_file).name
        key = case[1], name
        suite_groups.setdefault(key, (old_file, []))[1].append(case)
    total = Counter()
    for (profile, name), (old, group) in suite_groups.items():
        desktop = profile == "Desktop portable vigente" and name == "results.log"
        if not desktop and (profile != "Roku local vigente" or name not in suite_counts):
            raise ValueError(f"Unexpected profile in replay: {profile} / {name}")
        path = ROOT + ("portable-final.log" if desktop else f"roku/{name}")
        raw = committed_evidence(root, path)
        expected = outcomes((root / old).read_bytes())
        observed = outcomes(raw)
        group.sort(key=lambda r: int(r[6].rsplit(":", 1)[1]))
        if ([(d, label) for _, d, label in expected] != [(d, label) for _, d, label in observed]
                or len(group) != len(observed) or
                len(observed) != (receipt["desktop"]["preserved_portable_count"] if desktop
                                  else suite_counts[name])):
            raise ValueError(f"Replay population differs: {profile} / {name}")
        for case, (line, label, disposition) in zip(group, observed, strict=True):
            if (case[3], case[2]) != (disposition, label):
                raise ValueError(f"Replay result differs: {case[0]}")
            case[-2:] = [REVISION, f"{path}:{line}"]
            total[profile] += 1
    if total != {"Desktop portable vigente": 78, "Roku local vigente": 362}:
        raise ValueError("Product replay is incomplete")
    red = json.loads(committed_evidence(root, ROOT + "roku-range-red.json"))
    green = json.loads(committed_evidence(root, ROOT + "roku-range-green.json"))
    if ([r["id"] for r in red] != [r["id"] for r in green]
            or Counter(r["result"] for r in red) != {"PASS": 17, "FAIL": 3}
            or Counter(r["result"] for r in green) != {"PASS": 20}):
        raise ValueError("Focal range population differs")
    for filename, target, boundary in [
        ("roku-range-green.json", "XPR-PBI-ASIS-R04", "20 oráculos de rango, transporte simulado."),
        ("desktop-audio-evidence.json", "XPR-PBI-ASIS-D03", "Nueve mapas y audio sintético local, no Windows."),
        ("qualification-evidence.json", "XPR-COORD-OBL-PROFILES", "Custodia y controles sintéticos; no cierre de X02."),
    ]:
        authority = (ROOT.removesuffix("product/") if filename == "qualification-evidence.json"
                     else ROOT) + filename
        data = committed_evidence(root, authority)
        sheets["Evidence Register"]["rows"].append([
            target, filename, authority, audit.digest(data), len(data), "XPR-COORD-01",
            REVISION, "available", "verified_local_scope", "scoped_product_replay", RECEIPT,
        ])
        sheets["Traceability Matrix"]["rows"].append([
            authority, "EXERCISES_SCOPE", target, boundary, RECEIPT,
        ])
    summary["latest_product_replay"] = {
        "revision": REVISION, "case_counts": dict(total), "additional_cases_counted": 0,
        "scope": "historical_revision_only", "current_sources_qualified": False,
        "source_sha256": sources,
        "focal_range": {"red_fail": 3, "green_pass": 20},
        "windows_native": "NOT_RUN", "roku_physical": "NOT_RUN",
    }

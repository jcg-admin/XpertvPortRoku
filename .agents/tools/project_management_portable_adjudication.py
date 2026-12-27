"""Integra pruebas portables sin sumar replays ni adjudicar el producto."""

from collections import Counter
from project_management_source_paths import app_relative, current_path, revision_app

import json

import project_management_reconciliation as audit

PROOF = ".agents/workspace/agent-engineering/runs/coord-audit-portable/"
CONTINUATION = ".agents/workspace/agent-engineering/runs/coord-snapshot-continuation/"
INPUT_REV = "e684bd72c564c36bc7b24f83aabefd25e6efbcb7"
BRIDGE = "XuperTV Roku vmanguangua fixed/installer/XuperTvBridge.cs"
PROXY = "XuperTV Roku vmanguangua fixed/components/Tasks/TsAudioProxy.brs"
DIRECT = "XPR-COORD-OBL-D02-R02"


def require(condition, message):
    """Mantiene la identidad de los resultados admitidos."""
    if not condition:
        raise ValueError(message)


def successes(raw, allow_br_json=False):
    """Lee resultados individuales sin contar mensajes del intérprete."""
    rows = []
    for line, text in enumerate(raw.decode().splitlines(), 1):
        if text.startswith("PASS ") and text[5:].startswith("{"):
            try:
                case = json.loads(text[5:])
            except json.JSONDecodeError:
                if not allow_br_json:
                    raise
                # brs muestra de forma literal las comillas de una cadena JSON
                # anidada. No evaluar el log; comparar ambas cadenas exactas.
                observed, marker, remaining = text[5:].removeprefix('{"actual":').partition(',"expected":')
                expected, tail, label = remaining.rpartition(',"label":')
                require(bool(marker and tail and label.endswith("}") and observed == expected),
                        f"Invalid BrightScript JSON-text assertion: {line}")
                case = {"actual": observed, "expected": expected, "label": json.loads(label[:-1])}
            require(case["actual"] == case["expected"], f"Invalid local PASS: {line}")
            rows.append((line, case))
        require(not text.startswith("FAIL ") and text != "FAILURES= 1", "Observed local failure")
    return rows


def check_r03_source_binding(root, base):
    """Verifica la evidencia revisada sin comparar un proxy histórico con otro."""
    original = audit.git(root, "show", f"{base}:{PROXY}")
    if original == current_path(root, PROXY).read_bytes():
        return
    from project_management_runtime_moves import INTEGRAL_BACKLOG_RECEIPT, verified_source_revision
    receipt = audit.read(root, INTEGRAL_BACKLOG_RECEIPT)
    predecessor = receipt["base_source_revision"]
    app = revision_app(root, predecessor)
    previous_path = f"{app}/{app_relative(PROXY)}"
    current = verified_source_revision(root)
    successor = receipt["source_revision"]
    require(current is not None
            and original == audit.git(root, "show", f"{predecessor}:{previous_path}"),
            "R03 source differs without a verified baseline")
    # El PASS histórico se sigue atribuyendo a base, no al proxy actual.
    # verified_source_revision valida cada cambio posterior y el árbol activo.
    audit.git(root, "merge-base", "--is-ancestor", successor, current)
    current_path_in_git = f"{revision_app(root, current)}/{app_relative(PROXY)}"
    require(audit.git(root, "show", f"{current}:{current_path_in_git}")
            == current_path(root, PROXY).read_bytes(),
            "R03 active proxy differs from the verified source")


def apply(root, sheets, summary):
    """Vincula el alcance portable con las obligaciones y casos ya existentes."""
    receipt_path = PROOF + "receipt.json"
    receipt = audit.read(root, receipt_path)
    require(not any(receipt[k] for k in ("native_execution", "product_acceptance",
                                        "changes_to_bld07", "counted_in_current")),
            "Portable evidence cannot promote product")
    require(len(receipt["sha256"]) == 18, "Portable manifest population")
    for path, digest in receipt["sha256"].items():
        full = PROOF + path
        raw = audit.git(root, "show", f"{INPUT_REV}:{full}")
        require(audit.digest(raw) == digest and raw == (root / full).read_bytes(), "Portable evidence changed")
    executions = receipt["source_qualifications"]
    desktop = executions["Desktop_D02"]
    roku = executions["Roku_R02"]
    source = audit.git(root, "show", f"{desktop['revision']}:{BRIDGE}")
    require(audit.digest(source) == desktop["bridge_sha256"] and desktop["mutation_rejected"]
            and int((root / (PROOF + "desktop/mutation.exit")).read_text()) != 0, "Desktop source or mutant")
    for suite, count in zip(("bridge_transport", "session_ownership", "session_delivery"),
                            (35, 46, 64), strict=True):
        rows = successes((root / (PROOF + f"roku/{suite}.log")).read_bytes())
        require(len(rows) == count, f"Roku replay {suite}")
    require(roku["passed"] == [35, 46, 64]
            and executions["Roku_R04"]["duration_observations"] == 28
            and len((root / (PROOF + "roku/duration.log")).read_text().splitlines()) == 28
            and Counter(row["result"] for row in audit.read(root, PROOF + "roku/range/results.json")) ==
            {"PASS": 20}, "Non-additive Roku replay")
    path = PROOF + "desktop/cases.log"
    logs = (root / path).read_bytes()
    cases = [(i, text[5:]) for i, text in enumerate(logs.decode().splitlines(), 1)
             if text.startswith("PASS ")]
    require(len(cases) == desktop["pass"] == 5, "Desktop local case population")
    directed = sheets["Directed Results"]["rows"]
    for line, label in cases:
        directed.append(["Desktop / respuesta Bridge", label, "scoped_green", "PASS",
                         desktop["medium"], "directed_non_additive", desktop["revision"],
                         f"{path}:{line}", audit.digest(logs), label, label, DIRECT, receipt_path,
                         "NOT_RUN", "excluded"])
    pat_path = CONTINUATION + "pat-handover.log"
    pat = (root / pat_path).read_bytes()
    pat_cases = successes(pat, allow_br_json=True)
    base = receipt["management_base"]
    require(audit.digest(pat) == "e430a666c9e127feddf024c162f4781be944007acca8613122a948ed0e0b8352"
            and len(pat_cases) == 8 and b"FAILURES= 0" in pat, "R03 local evidence changed")
    check_r03_source_binding(root, base)
    for line, case in pat_cases:
        directed.append(["Roku / remapeo PAT-PMT", case["label"], "scoped_green", "PASS",
                         "brs local / paquetes sintéticos", "directed_non_additive", base,
                         f"{pat_path}:{line}", audit.digest(pat), json.dumps(case["expected"]),
                         json.dumps(case["actual"]), "REC-03 (alcance acotado)",
                         "doc/architecture/ts-proxy.rst", "NOT_RUN", "excluded"])
    for subject, evidence, kind, revision, boundary in (
        (DIRECT, path, "portable_response_writer", desktop["revision"],
         "5 PASS y mutante rechazado; sin socket, NTFS ni producto aceptado."),
        (DIRECT, PROOF + "roku/r02-summary.log", "nonadditive_replay", roku["revision"],
         "35/46/64 repetidos bajo dobles; no se suman ni verifican HTTP."),
        ("XPR-TSK-ASIS-R04-04", PROOF + "roku/range/results.json", "nonadditive_replay", roku["revision"],
         "20 repetidos y 28 observaciones de duración, no 48 PASS."),
        ("XPR-TSK-ASIS-R03-01", pat_path, "bounded_local_discriminant", base,
         "8 controles de inventario; no acreditan reproducción física."),
        ("XPR-TSK-ASIS-Q03-07", CONTINUATION + "q03-07-verification.json", "partial_local_evidence", INPUT_REV,
         "40 localizadores y 11 controles; revisión de calidad parcial; el esquema 0.2.0 se verifica por separado."),
    ):
        raw = (root / evidence).read_bytes()
        sheets["Evidence Register"]["rows"].append([subject, kind, evidence, audit.digest(raw), len(raw),
            "XPR-COORD-01", revision, "available", "verified_scoped_receipt", kind, receipt_path])
        sheets["Traceability Matrix"]["rows"].append([evidence, "EVIDENCES", subject, kind, receipt_path])
        sheets["Compliance Matrix"]["rows"].append([subject, kind, boundary, evidence])
    summary["portable_cut"] = {"prior_receipt_verified": True, "desktop_new_scoped_pass": 5,
        "roku_r02_replay": 145, "roku_r04_replay": 20, "roku_r04_duration_observations": 28,
        "roku_r03_new_scoped_pass": 8, "native_execution": "NOT_RUN"}
    summary["audit_populations"]["directed_phase_records"] = len(directed)

"""Registra dos adjudicaciones nativas sin cerrar de más ni repetir casos."""

import project_management_reconciliation as audit

SOURCE = "doc/project-management/planning/quality/d05-successor-native-return.json"
D05 = "XPR-COORD-OBL-D05"
PBI = "XPR-PBI-ASIS-D05"


def apply(root, sheets, summary):
    """Preserva evidencia anterior y acota el trabajo restante a flags ACL."""
    data = audit.read(root, SOURCE)
    cases = data["cases"]
    acl = cases["acl_denial"]
    abrupt = cases["abrupt_child_reopen"]
    if (data["authority"]["message"] != "Sentinel_372549c8752081918383be8dd06aac6d"
            or data["campaign_0007_reexecuted"] or not data["continue_obligation_for_acl"]
            or set(cases) != {"acl_denial", "abrupt_child_reopen"}
            or abrupt["disposition"] != "accepted_native_windows_ntfs"
            or abrupt["result"]["exit_code"] != 0 or abrupt["result"]["observed"] != "PASS"
            or not abrupt["result"]["observation_validation"] or abrupt["result"]["timed_out"]
            or abrupt["variants"] != ["equal_byte_successor", "original_owned"]
            or acl["disposition"] != "open_flags_not_recorded" or acl["identified_flags"] is not None
            or acl["result"]["observed"] != "REVIEW" or acl["result"]["exit_code"] != 1
            or acl["result"]["observation_validation"] or acl["result"]["timed_out"]
            or {r["target"] for r in acl["objects"]} != {"owned_file", "fixture_directory"}
            or len(acl["objects"]) != 2
            or any(r["baseline_dacl_count"] != 3 or r["restored_dacl_count"] != 3
                   or r["introduced_explicit_rule_count"] or not r["raw_ordered_dacl_equal"]
                   or r["dacl_flags_equal"] or r["sddl_equal"] for r in acl["objects"])):
        raise ValueError("D05 original native disposition changed")
    rev = data["supplement_sources"]
    audit.git(root, "merge-base", "--is-ancestor", rev, "HEAD")
    readiness = summary["hybrid_readiness"]
    successor = readiness["kits"]["windows_d05_successor"]
    successor.update(executed=2, accepted=1, review=1)
    readiness["kits_not_run"] -= 1
    evidence = sheets["Evidence Register"]["rows"]
    trace = sheets["Traceability Matrix"]["rows"]
    old = next(row for row in evidence if row[1] == successor["archive"])
    old[9] = "native_supplement_executed"
    for row in trace:
        if row[0] == old[2] and row[1] == "EVIDENCES":
            row[3] = "native_supplement_executed"
    for case, row in cases.items():
        locator = "Library:" + row["library_file_id"]
        evidence.append([D05, case, locator, row["sha256"], row["bytes"], "Dirección", rev,
                         "available", row["disposition"], "d05_successor_native_result", SOURCE])
        trace.append([locator, "EVIDENCES", D05, row["disposition"], SOURCE])
        sheets["References"]["rows"].append([row["disposition"], case, SOURCE])
    raw = (root / SOURCE).read_bytes()
    evidence.append([D05, "D05 scope adjudication", SOURCE, audit.digest(raw), len(raw),
                     "XPR-COORD-01", rev, "available", "verified_originals", "d05_native_scope", SOURCE])
    trace.append([SOURCE, "EVIDENCES", D05, "d05_native_scope", SOURCE])
    trace.append([D05, "REALIZES", PBI, "native_partial_scope", SOURCE])
    action = next(row for row in sheets["Action Register"]["rows"] if row[0] == D05)
    action[7] = ("Corte abrupto aceptado en Windows/NTFS en las dos variantes; no repetir. "
                 "ACL abierta: las ACE coinciden; identificar flags de presencia, origen, protección "
                 "y autoherencia en archivo y directorio sin relajar la comparación.")
    action[8] += " | " + SOURCE
    backlog = sheets["Product Backlog"]
    item = next(row for row in backlog["rows"] if row[0] == PBI)
    column = backlog["headers"].index("PBI outstanding condition")
    item[column] = " | ".join(filter(None, [item[column], action[7]]))
    summary["d05_successor_adjudication"] = {"accepted_native": 1, "acl_pending": 1, "obligation_closed": False}
    kit = data["acl_only_diagnostic"]
    proof = (root / kit["proof"]).read_bytes()
    if (kit["case"] != "acl_denial" or kit["abrupt_included"]
            or kit["status"] != "COMPILED_NOT_RUN" or not kit["custody_verified"]
            or audit.digest(proof) != kit["proof_sha256"]):
        raise ValueError("Flags-only delivery cannot requalify abrupt interruption")
    rev = kit["source_revision"]
    audit.git(root, "merge-base", "--is-ancestor", rev, "HEAD")
    locator = "Library:" + kit["library_file_id"]
    evidence.append([D05, kit["archive"], locator, kit["sha256"], kit["bytes"],
                     "XPR-COORD-01", rev, "available", "custody_verified", "prepared_native_not_run", SOURCE])
    trace.append([locator, "EVIDENCES", D05, "prepared_native_not_run", SOURCE])
    readiness["kits_not_run"] += 1
    readiness["kits"]["windows_d05_acl_flags"] = {
        "archive": kit["archive"], "prepared": 1, "executed": 0,
    }
    action[7] += " Diagnóstico exclusivo ACL entregado; ejecución pendiente."


ACL_RESULT = "doc/project-management/planning/quality/d05-acl-flags-return.json"


def apply_flags_result(root, sheets, summary):
    """Acota la diferencia sin inferir que sea inocua ni relajar el criterio."""
    data = audit.read(root, ACL_RESULT)
    original = audit.read(root, SOURCE)["acl_only_diagnostic"]
    expected = {"changed": {"auto_inherited": [False, True]}, "ace_count": 3,
                "same_dacl_order_and_fingerprint": True, "temporary_ace": 0}
    if (data["authority_message"] != "Sentinel_a6c6f2e539588191b290e53aba8e5be1"
            or data["validator"] != "REVIEW" or data["exit_code"] != 1
            or data["abrupt_reexecuted"] or data["campaign_0007_reexecuted"]
            or data["post_restore_recovery_verified"]
            or data["kit_sha256"] != original["sha256"]
            or data["objects"] != {"owned_file": expected, "fixture_directory": expected}):
        raise ValueError("ACL REVIEW disposition changed")

    evidence = sheets["Evidence Register"]["rows"]
    kit = next(row for row in evidence if row[1] == original["archive"])
    kit[9] = "acl_flags_diagnostic_executed_review"
    trace = sheets["Traceability Matrix"]["rows"]
    for row in trace:
        if row[0] == kit[2] and row[1] == "EVIDENCES":
            row[3] = kit[9]
    locator = "Library:" + data["library_file_id"]
    evidence.append([
        D05, "ACL flags return", locator, data["archive_sha256"], data["bytes"],
        "Dirección", original["source_revision"], "available", "REVIEW",
        "acl_flag_transition_observed", ACL_RESULT,
    ])
    trace.append([locator, "EVIDENCES", D05, "acl_flag_transition_observed", ACL_RESULT])
    readiness = summary["hybrid_readiness"]
    readiness["kits"]["windows_d05_acl_flags"].update(executed=1, review=1)
    readiness["kits_not_run"] -= 1
    refs = sheets["References"]["rows"]
    refs.append(["acl_review_auto_inherited", "auto_inherited: false → true en archivo y directorio", ACL_RESULT])
    next_step = ("Corte abrupto aceptado; no repetir. ACL en REVIEW: auto_inherited false → true "
                 "en ambos objetos. DACL ordenada igual; medir el flag después de DENY y tras "
                 "retirarlo; no se acredita la recuperación posterior.")
    action = next(row for row in sheets["Action Register"]["rows"] if row[0] == D05)
    previous_step = action[7].removesuffix(" Diagnóstico exclusivo ACL entregado; ejecución pendiente.")
    action[7] = next_step
    action[8] += " | " + ACL_RESULT
    backlog = sheets["Product Backlog"]
    item = next(row for row in backlog["rows"] if row[0] == PBI)
    col = backlog["headers"].index("PBI outstanding condition")
    item[col] = item[col].replace(previous_step, next_step)
    sheets["Audit Findings"]["rows"].append([
        D05, "Cambio de SE_DACL_AUTO_INHERITED después de restaurar", "open",
        "En archivo y directorio; no demuestra causa ni cambio de acceso efectivo.",
        ACL_RESULT, "Medir después de agregar DENY y tras retirarlo, preservando el criterio estricto.",
    ])

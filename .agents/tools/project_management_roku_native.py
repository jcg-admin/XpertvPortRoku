"""Consolida la campaña física del canal completo sin trasladar veredictos."""

import project_management_reconciliation as audit
from project_management_roku_candidate import HLS_DELIVERY, KEY, PBI, TASK

RUN = ".agents/workspace/product-characterization/runs/coord-roku-native/"
SOURCE = RUN + "delivery.json"
GROUPS = {
    "startup": {"RO-01"}, "live_audio": {"RO-04", "RO-06"},
    "duration_seek_subtitles": {"RO-05", "RO-07"},
    "codec_transition": {"RO-12", "RO-14", "RO-15", "RO-16", "RO-17", "RO-18"},
    "autonomy": {"RO-08", "RO-09", "RO-10", "RO-11"},
}


def apply(root, sheets, summary):
    """Conserva 0003 como candidato activo y distingue su perfil instrumentado."""
    data = audit.read(root, SOURCE)
    current = audit.read(root, HLS_DELIVERY)
    profile = data["instrumented"]
    proof = audit.read(root, RUN + "instrumented-build-proof.json")
    audit.git(root, "merge-base", "--is-ancestor", data["candidate_revision"], profile["source_revision"])
    audit.git(root, "merge-base", "--is-ancestor", profile["source_revision"], "HEAD")
    partial = data["partial_cases"]
    if (data["previous_0002_state"] != "superseded_in_active_native_qualification"
            or data["candidate_sha256"] != current["sha256"]
            or data["installed"] != "confirmed_by_direction"
            or data["physical_runner_execution"] != "NOT_RUN" or data["physical_acceptance"] != "not_granted"
            or set(partial) != {"RO-01", "RO-03", "RO-04", "RO-12"}
            or {key: set(value) for key, value in data["permanent_campaign"].items()} != GROUPS
            or profile["scope"] != "full_app_instrumented_not_a_replacement"
            or profile["physical"] != "NOT_RUN" or profile["version"] != "2.0.53"
            or not profile["roundtrip"] or profile["sha256"] != proof["candidate_sha256"]
            or profile["source_revision"] != proof["source_revision"]):
        raise ValueError("Native Roku campaign disposition is not supported")
    for name, digest in data["evidence_sha256"].items():
        if audit.digest((root / (RUN + name)).read_bytes()) != digest:
            raise ValueError("Native Roku proof changed")

    refs = sheets["References"]["rows"]
    for row in refs:
        if row[0] == "roku_only_0001_installed":
            row[0] = "roku_only_installed"
        if row[0] == "roku_only_product_not_run" and row[1] in partial and row[2] == HLS_DELIVERY:
            row[0] = "roku_only_0003_observed_partial"
            row[1] += " | " + partial[row[1]]
            row[2] = SOURCE
    refs.append(["roku_only_installed", current["candidate"], SOURCE])
    refs.append(["roku_native_runner_prepared", "BrightScript + observador externo | NOT_RUN", SOURCE])
    for name, cases in GROUPS.items():
        refs.append(["roku_native_permanent_campaign", name + " | " + " | ".join(sorted(cases)), SOURCE])
    for row in sheets["Deliverables"]["rows"]:
        if row[0] == "XuperTV-Roku-only-candidate-0002.zip":
            row[1] = "technical_accepted_superseded_native"
        elif row[0] == current["candidate"]:
            row[1] = "installed_physical_partial_active"
    sheets["Deliverables"]["rows"].append([
        profile["name"], "instrumented_test_profile_not_run", profile["source_revision"],
        SOURCE, "native_tooling",
    ])
    locator = "Library:" + profile["library_file_id"]
    sheets["Evidence Register"]["rows"].append([
        TASK, profile["name"], locator, profile["sha256"], profile["bytes"], "XPR-COORD-01",
        profile["source_revision"], "available", "custody_verified", "instrumented_profile_not_run", SOURCE,
    ])
    sheets["Traceability Matrix"]["rows"].append([locator, "EXERCISES_SCOPE", KEY, "native_tooling_not_run", SOURCE])
    sheets["Traceability Matrix"]["rows"].append([SOURCE, "EXERCISES_SCOPE", KEY, "direction_observed_partial", SOURCE])
    action = ("P0: campaña permanente del canal completo 0003; RO-14 se traslada desde 0002. "
              "Consolidar duración, subtítulos, HLS y audio; usar monitor externo y perfil "
              "BrightScript instrumentado cuando la decisión no se pueda observar en 0003. "
              "Las comparaciones ACL D05 no bloquean C06.")
    backlog = sheets["Product Backlog"]
    next(row for row in backlog["rows"] if row[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] = action
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] = action
    task[20] += " | " + SOURCE
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + SOURCE
    rtm[12] = ("0003 vigente: instalación y cuatro casos con observaciones parciales. "
               "RO-14 y audio, duración, subtítulos y HLS en campaña permanente. "
               "Perfil instrumentado y ejecutor sin ejecución física; autonomía no aceptada.")
    summary["roku_only_candidate"].update(physically_installed=2, physical_not_run=14)
    summary["roku_native_campaign"] = {"current_partial": 4, "groups": len(GROUPS),
                                       "instrumented_profiles_pending": 1,
                                       "native_accepted": 0}

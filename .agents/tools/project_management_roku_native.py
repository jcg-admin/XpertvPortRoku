"""Consolida la campaña física del canal completo sin trasladar veredictos."""

from pathlib import Path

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


CATALOG = ".agents/workspace/product-characterization/runs/coord-roku-catalog/"
CATALOG_SOURCE = CATALOG + "receipt.json"


def apply_catalog_finding(root, sheets, summary):
    """No confunde launch/ECP con disponibilidad del Portal ni depuración de códecs."""
    data = audit.read(root, CATALOG_SOURCE)
    current = audit.read(root, HLS_DELIVERY)
    local = audit.read(root, CATALOG + "local-catalog.json")
    revision = local["source_revision"]
    audit.git(root, "merge-base", "--is-ancestor", revision, "HEAD")
    counts = data["local_case_counts"]
    if (data["candidate_sha256"] != current["sha256"] or data["candidate_version"] != "2.0.52"
            or data["reinstalled"] is not False or data["ecp"]["launch_dev"] != [200, 204]
            or data["functional_acceptance"] != "not_granted"
            or data["native_correction_execution"] != "NOT_RUN" or not data["local_build_only"]
            or data["root_cause"]["provider_availability"] != "unverified"
            or len(data["references"]) != 15 or local["native"] != "NOT_RUN"):
        raise ValueError("Unsupported attribution of Roku catalog timeout")
    for name, digest in data["evidence_sha256"].items():
        if audit.digest((root / (CATALOG + name)).read_bytes()) != digest:
            raise ValueError("Catalog evidence changed")
    for name, prefix, number in (("catalog-red.log", b"FAIL ", counts["ui_legacy_fail"]),
                                 ("catalog-green.log", b"PASS ", counts["ui_corrected_pass"]),
                                 ("parser-red.log", b"FAIL ", counts["parser_legacy_fail"]),
                                 ("parser-green.log", b"PASS ", counts["parser_corrected_pass"]),
                                 ("transport.log", b"PASS ", counts["transport_pass"])):
        raw = (root / (CATALOG + name)).read_bytes()
        if sum(row.startswith(prefix) for row in raw.splitlines()) != number:
            raise ValueError("Incorrect Roku catalog result counts")

    refs = sheets["References"]["rows"]
    refs.append(["roku_catalog_local_fix_pending_physical", "filter página 1 | timeout_20s", CATALOG_SOURCE])
    for name, category in (("catalog-red.log", "roku_catalog_baseline_fail"),
                           ("parser-red.log", "roku_catalog_baseline_fail"),
                           ("catalog-green.log", "roku_catalog_fixed_local"),
                           ("parser-green.log", "roku_catalog_fixed_local")):
        prefix = "FAIL " if category.endswith("_fail") else "PASS "
        for line in (root / (CATALOG + name)).read_text().splitlines():
            if line.startswith(prefix):
                refs.append([category, line[len(prefix):], CATALOG + name])
    sheets["Audit Findings"]["rows"].append([
        KEY, "Filtro de catálogo: timeout y propiedad de resultados",
        "fixed_local_pending_native", "0003 abre sin reinstalar; no se muestran canales en esta "
        "observación. Se reproduce un defecto local de recuperación de filter, no la causa "
        "de la indisponibilidad del proveedor ni del catálogo de vivo.",
        CATALOG_SOURCE, "Revalidar RO-01 a RO-04 con evidencia separada del estado ECP y de la sesión.",
    ])
    sheets["Traceability Matrix"]["rows"].append([
        CATALOG_SOURCE, "EXERCISES_SCOPE", KEY, "catalog_recovery_local_only", CATALOG_SOURCE,
    ])
    next_step = ("P0: C06 vigente. Arranque 0003 reconfirmado; comprobar autorización, renovación "
                 "y catálogo por separado. Corrección de filter bajo prueba local, no instalada. "
                 "403 ECP y VOD/Live no se adjudican como HEVC ni falla de instalación.")
    row = next(item for item in sheets["Task Board"]["rows"] if item[0] == TASK)
    row[19] = next_step
    row[20] += " | " + CATALOG_SOURCE
    backlog = sheets["Product Backlog"]
    next(item for item in backlog["rows"] if item[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] = next_step
    rtm = next(item for item in sheets["Operational RTM"]["rows"] if item[0] == KEY)
    rtm[10] += " | " + CATALOG_SOURCE
    rtm[12] += " Catálogo: timeout observado en 0003; corrección local sin aceptación nativa."
    summary["roku_catalog_recovery"] = {"legacy_fail": 12, "local_pass": 37, "transport_pass": 9,
                                         "native_accepted": 0}


CANDIDATE = ".agents/workspace/product-characterization/runs/coord-roku-only-0004/"
CANDIDATE_RECEIPT = CANDIDATE + "delivery.json"


def apply_catalog_candidate(root, sheets, summary):
    """Admite 0004 a cualificación preservando el alcance histórico de 0003."""
    data = audit.read(root, CANDIDATE_RECEIPT)
    proof = audit.read(root, CANDIDATE + "build-proof.json")
    revision = data["build_revision"]
    audit.git(root, "merge-base", "--is-ancestor", data["baseline_revision"], revision)
    audit.git(root, "merge-base", "--is-ancestor", revision, "HEAD")
    directed = {"catalog": 31, "parser": 6, "transport": 9,
                "startup-routing": 34, "transition": 18, "variants": 35}
    if (data["version"] != "2.0.54" or proof["source_revision"] != revision
            or proof["candidate_sha256"] != data["sha256"]
            or proof["candidate_bytes"] != data["bytes"] or len(proof["files"]) != 69
            or proof["compiler_diagnostics"] != 0 or proof["native"] != "NOT_RUN"
            or data["roundtrip_verified"] is not True or data["identical_builds"] != 2
            or data["functional_acceptance"] != "not_granted"
            or data["baseline_pass"] != 362 or len(data["baseline"]) != 11
            or sum(item["pass"] for item in data["baseline"].values()) != 362
            or any(item["fail"] for item in data["baseline"].values())
            or data["physical_cases"] != {f"RO-{i:02}": "NOT_RUN" for i in range(1, 19)}
            or set(data["directed"]) != set(directed)):
        raise ValueError("Invalid Roku-only catalog candidate evidence")
    for suite, count in directed.items():
        item = data["directed"][suite]
        raw = (root / (CANDIDATE + suite + ".pass.log")).read_bytes()
        if (item != {"pass": count, "fail": 0, "additive": False, "sha256": audit.digest(raw)}
                or len(raw.splitlines()) != count
                or not all(line.startswith(b"PASS ") for line in raw.splitlines())):
            raise ValueError("Incomplete Roku-only catalog candidate replay")

    refs = sheets["References"]["rows"]
    for row in refs:
        if row[0] == "roku_only_product_not_run" and row[2] == HLS_DELIVERY:
            row[0] = "roku_only_0003_no_physical_result"
    refs.append(["roku_only_candidate_delivered", data["archive"], CANDIDATE_RECEIPT])
    refs.extend(["roku_only_product_not_run", case, CANDIDATE_RECEIPT]
                for case in data["physical_cases"])
    deliverables = sheets["Deliverables"]["rows"]
    next(row for row in deliverables if row[0] == "XuperTV-Roku-only-candidate-0003.zip")[
        1] = "installed_historical_partial_rollback"
    deliverables.append([data["archive"], "ready_for_manual_sideload_not_run",
                         revision, CANDIDATE_RECEIPT, "product_candidate"])
    locator = "Library:" + data["archive_library_file_id"]
    sheets["Evidence Register"]["rows"].append([
        TASK, data["archive"], locator, data["sha256"], data["bytes"], "XPR-COORD-01",
        revision, "available", "custody_verified", "product_candidate_prepared", CANDIDATE_RECEIPT,
    ])
    sheets["Traceability Matrix"]["rows"].append([
        locator, "EXERCISES_SCOPE", KEY, "catalog_candidate_native_not_run", CANDIDATE_RECEIPT,
    ])
    action = ("P0: cualificar 0004: arranque, reutilización y renovación de sesión, "
              "Vivo/VOD, cambio de sección y reintentos. C06 activa. "
              "0003 histórico y disponible para reversión; sin traslado de resultados.")
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] = action
    task[20] += " | " + CANDIDATE_RECEIPT
    backlog = sheets["Product Backlog"]
    next(row for row in backlog["rows"] if row[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] = action
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + CANDIDATE_RECEIPT
    rtm[12] = ("0003 histórico: cuatro observaciones parciales. 0004 listo para "
               "cualificación: 18 casos NOT_RUN; sin aceptación de autonomía.")
    summary["roku_only_candidate"].update(delivered=4, physical_not_run=18)
    summary["roku_catalog_candidate"] = {"version": data["version"], "baseline_pass": 362,
                                         "physical_not_run": 18, "native_accepted": 0}


PHYSICAL_OBSERVATION = CANDIDATE + "physical-observation.json"


def apply_catalog_physical_observation(root, sheets, summary):
    """Adjudica dentro de la campaña existente, sin sumar criterios como casos."""
    data = audit.read(root, PHYSICAL_OBSERVATION)
    build = audit.read(root, CANDIDATE_RECEIPT)
    cases = data["cases"]
    states = {case: row["status"] for case, row in cases.items()}
    if (data["source"] != "direction_observed_not_rerun"
            or data["version"] != build["version"] or data["archive_sha256"] != build["sha256"]
            or data["package_after_home"] != "installed_confirmed_by_direction_in_development_installer"
            or data["ecp_reopen"] != {"http_status": 200, "app_opened": True, "reinstalled": False}
            or data["live_root_cause"] != "unverified"
            or data["functional_acceptance"] != "not_granted"
            or states != {"RO-01": "FAIL", "RO-02": "REVIEW", "RO-03": "REVIEW", "RO-04": "FAIL"}
            or cases["RO-01"]["criteria"] != {"installation": "PASS", "initial_startup": "PASS",
                                              "home_tile_persistence": "FAIL", "reopen_from_home": "BLOCKED",
                                              "package_persists_after_home": "PASS",
                                              "ecp_reopen_after_home": "PASS"}
            or cases["RO-02"]["criteria"] != {"session_reuse": "PASS", "session_renewal": "PENDING"}
            or cases["RO-03"]["criteria"] != {"live_catalog": "PASS", "movie_catalog": "PASS",
                                              "series_catalog": "PASS", "paging_search_section_change": "PENDING"}
            or cases["RO-04"]["criteria"] != {"live_initial_picture_one_channel": "PASS",
                                              "live_initial_audio_one_channel": "PASS",
                                              "live_audiovisual_continuity_black_screen": "FAIL"}):
        raise ValueError("Unsupported physical disposition for Roku-only 0004")
    refs = sheets["References"]["rows"]
    active = [row for row in refs if row[0] == "roku_only_product_not_run"
              and row[2] == CANDIDATE_RECEIPT]
    if len(active) != 18 or {row[1] for row in active} != set(build["physical_cases"]):
        raise ValueError("Roku-only 0004 physical case population changed")
    for row in active:
        if row[1] in cases:
            row[0] = "roku_only_product_" + states[row[1]].lower()
            row[2] = PHYSICAL_OBSERVATION
    refs.append(["roku_only_installed", build["archive"], PHYSICAL_OBSERVATION])
    for case, outcome in cases.items():
        refs.extend(["roku_only_criterion_" + status.lower(), case + " | " + criterion,
                     PHYSICAL_OBSERVATION] for criterion, status in outcome["criteria"].items())
    deliverables = sheets["Deliverables"]["rows"]
    next(row for row in deliverables if row[0] == build["archive"])[1] = "installed_physical_fail_open"
    sheets["Traceability Matrix"]["rows"].append([
        PHYSICAL_OBSERVATION, "EXERCISES_SCOPE", KEY, "direction_observed_active_candidate", PHYSICAL_OBSERVATION,
    ])
    findings = sheets["Audit Findings"]["rows"]
    findings.extend([
        [KEY, "0004: XuperTV deja de verse tras Home", "open", "RO-01: arranque sí; ícono no; "
         "reapertura desde menú bloqueada. Paquete presente y reapertura ECP sin reinstalar.",
         PHYSICAL_OBSERVATION, "Contrastar la visibilidad del menú sin tocar el canal instalado."],
        [KEY, "0004: se interrumpe la reproducción de Vivo", "open", "RO-04: un canal mostró imagen y "
         "audio por unos segundos; luego pantalla negra. No se atribuye a proveedor, HEVC, red o sesión.",
         PHYSICAL_OBSERVATION, "Cotejar segmentos, buffering, expiración de fuente, recuperación "
         "y eventos tardíos del nodo Video."],
    ])
    action = ("P0 C06 / 0004: RO-01/04 FAIL; reapertura desde menú BLOCKED por ícono ausente. "
              "RO-03 REVIEW: Vivo, películas y series cargan; no se acredita paginación o cambios. "
              "Paquete presente y reapertura ECP sin reinstalar. "
              "RO-02 REVIEW: reutilización confirmada sin credenciales, renovación pendiente. "
              "RO-04: inicio con imagen y audio, continuidad FAIL; investigar pantalla negra.")
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] = action
    task[20] += " | " + PHYSICAL_OBSERVATION
    backlog = sheets["Product Backlog"]
    next(row for row in backlog["rows"] if row[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] = action
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + PHYSICAL_OBSERVATION
    rtm[12] = action + " No se concede aceptación física ni de autonomía."
    summary["roku_only_candidate"].update(physically_installed=3, physical_not_run=14)
    summary["roku_catalog_candidate"].update(physical_not_run=14, physical_fail=2, physical_review=2)
    summary["roku_catalog_physical"] = {"failed_cases": 2, "partial_cases": 2, "blocked_criteria": 1}


PARALLEL_QUALIFICATION = CANDIDATE + "parallel-qualification.json"


def apply_parallel_qualification(root, sheets, summary):
    """Vincula el laboratorio sin contarlo como candidato o mérito físico."""
    record = audit.read(root, PARALLEL_QUALIFICATION)
    packages = audit.read(root, "tests/roku/native/packages.json")
    lab = packages[record["lab_registered_version"]]
    evidence = audit.read(root, lab["proof_path"])
    original = packages[record["physical_candidate"]]
    monitor = record["last_monitor"]
    authorization = record["lab_installation_authorization"]
    audit.git(root, "merge-base", "--is-ancestor", lab["receipt_revision"], "HEAD")
    if (record["lab_package"] != lab["name"]
            or record["lab_registered_version"] != "2.0.154"
            or record["physical_candidate"] != "2.0.54"
            or record["lab_physical"] != "NOT_RUN"
            or record["authority_to_install"] != "Direction"
            or authorization != {
                "source": "Sentinel_f34771dbca848191b94f141e19d53538",
                "by": "Direction",
                "mode": "supervised_physical_installation",
                "version": record["lab_registered_version"],
                "sha256": lab["sha256"],
                "installation_confirmed": False,
            }
            or evidence["native_execution"] != "NOT_RUN" or evidence["installed"] is not False
            or evidence["engineering_only"] is not True or evidence["reproducible_builds"] != 2
            or evidence["archive"]["sha256"] != original["sha256"]
            or evidence["candidate_sha256"] != lab["sha256"]
            or evidence["source_revision"] != lab["revision"]
            or monitor["samples"] != monitor["expected_foreground"] + monitor["foreground_unavailable"]
            or monitor["expected_foreground"] != monitor["media_forbidden"] + monitor["media_transport_unavailable"]
            or monitor["media_states"] != 0):
        raise ValueError("Unsupported Roku lab readiness or physical attribution")

    sheets["References"]["rows"].append([
        "roku_0004_lab_ready_not_run", lab["name"], PARALLEL_QUALIFICATION,
    ])
    sheets["References"]["rows"].append([
        "roku_0004_lab_install_authorized", authorization["source"], PARALLEL_QUALIFICATION,
    ])
    sheets["Deliverables"]["rows"].append([
        lab["name"], "engineering_profile_authorized_not_run", lab["revision"],
        PARALLEL_QUALIFICATION, "native_tooling",
    ])
    locator = "Library:" + record["lab_library_file_id"]
    sheets["Evidence Register"]["rows"].append([
        TASK, lab["name"], locator, lab["sha256"], evidence["candidate_bytes"], record["ownership"],
        lab["revision"], "available", "custody_verified", "instrumented_profile_not_run", PARALLEL_QUALIFICATION,
    ])
    sheets["Traceability Matrix"]["rows"].append([
        locator, "EXERCISES_SCOPE", KEY, "native_tooling_not_run", PARALLEL_QUALIFICATION,
    ])
    sheets["Audit Findings"]["rows"].append([
        KEY, "0004: el monitor no obtuvo estados del reproductor", "open",
        "Dirección: 33 muestras; 25 app al frente, 8 sin respuesta. Media: 23 HTTP 403 y "
        "2 fallas de transporte. No prueba falla del proveedor ni estado de Video.",
        PARALLEL_QUALIFICATION, "Cotejar Video en BrightScript con el perfil LAB y observación audiovisual.",
    ])
    action = (" LAB C06 2.0.154 autorizado por Dirección para instalación supervisada, sin acta de "
              "instalación ni ejecución. RO-04 exige cronología "
              "de pantalla negra y recuperación en Roku; RO-01 y RO-02 siguen separados. "
              "No bloquea el trabajo de reproducción, Desktop D05 o regresión Build/Quality.")
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += action
    task[20] += " | " + PARALLEL_QUALIFICATION
    backlog = sheets["Product Backlog"]
    next(row for row in backlog["rows"] if row[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] += action
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + PARALLEL_QUALIFICATION
    rtm[12] += action
    summary["parallel_qualification"] = {"engineering_profiles_ready": 1, "engineering_native_results": 0,
                                         "engineering_install_authorizations": 1}


PARALLEL_INCREMENTS = CANDIDATE + "parallel-increments.json"


def apply_parallel_increments(root, sheets, summary):
    """Acota las mejoras verificadas sin cambiar la adjudicación de sus obligaciones."""
    records = audit.read(root, PARALLEL_INCREMENTS)
    roku, desktop, quality = (records[name] for name in ("roku", "desktop", "build_quality"))
    for increment in (roku, desktop, quality):
        revision = increment["integrated_revision"]
        audit.git(root, "merge-base", "--is-ancestor", records["base"], revision)
        audit.git(root, "merge-base", "--is-ancestor", revision, "HEAD")
    proof_path = CANDIDATE + "lab-pair-verification.json"
    proof = audit.read(root, proof_path)
    if (any(records[name] is not False for name in
            ("promoted", "physical_installation", "new_candidate_zip"))
            or roku["assignment"] != TASK or roku["physical"] != "NOT_RUN"
            or (roku["red_pass"], roku["green_pass"]) != (356, 362)
            or desktop["acl_disposition"] != "REVIEW" or desktop["abrupt_disposition"] != "accepted_previously"
            or desktop["local_pass"] != 7 or quality["local_pass"] != 35
            or quality["physical"] != "NOT_RUN" or proof["native_execution"] != "NOT_RUN"
            or proof["scope"] != "offline_packaging_only" or proof["unchanged_members"] != 67
            or proof["changed_members"] != ["components/5ac93.brs", "manifest"]
            or quality["proof_sha256"] != audit.digest((root / proof_path).read_bytes())):
        raise ValueError("Unsupported scope for parallel qualification increments")

    handoff = roku["master_handoff"]
    audit.git(root, "merge-base", "--is-ancestor", handoff["revision"], "HEAD")
    if (handoff["scope"] != "future_roku_overlay_only" or handoff["physical"] != "NOT_RUN"
            or (handoff["red_fail"], handoff["green_pass"], handoff["integrated_variant_pass"]) != (2, 10, 35)
            or set(handoff["logs"]) != {"master-handoff-red.log", "master-handoff-green.log"}):
        raise ValueError("Unsupported scope for Roku master handoff")
    for phase, prefix, count in (("red", b"FAIL ", 2), ("green", b"PASS ", 10)):
        name = f"master-handoff-{phase}.log"
        raw = (root / (CANDIDATE + name)).read_bytes()
        if (audit.digest(raw) != handoff["logs"][name]
                or sum(line.startswith(prefix) for line in raw.splitlines()) != count):
            raise ValueError("Incorrect Roku master handoff evidence")
        sheets["Traceability Matrix"]["rows"].append([
            CANDIDATE + name, "EXERCISES_SCOPE", KEY, f"local_master_handoff_{phase}", PARALLEL_INCREMENTS,
        ])

    sheets["Traceability Matrix"]["rows"].extend([
        [PARALLEL_INCREMENTS, "EXERCISES_SCOPE", KEY, "live_window_local_correction", PARALLEL_INCREMENTS],
        [proof_path, "EXERCISES_SCOPE", KEY, "engineering_pair_offline_only", PARALLEL_INCREMENTS],
    ])
    refs = sheets["References"]["rows"]
    refs.extend([
        ["parallel_local_roku_live_window", roku["integrated_revision"], PARALLEL_INCREMENTS],
        ["parallel_local_desktop_acl_validator", desktop["integrated_revision"], PARALLEL_INCREMENTS],
        ["parallel_local_lab_pair", quality["integrated_revision"], proof_path],
    ])
    finding = next(row for row in sheets["Audit Findings"]["rows"]
                   if row[0] == KEY and row[1] == "0004: se interrumpe la reproducción de Vivo")
    finding[5] += (" Corrección local del refresco: una ventana con segmentos nuevos sale del "
                   "bucle síncrono; el overlay conserva la URL y las cabeceras del master alterno. "
                   "No hay latencia o continuidad acreditada en Roku.")
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[20] += " | " + PARALLEL_INCREMENTS
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + PARALLEL_INCREMENTS
    rtm[12] += " Regresión Live integrada en fuentes; no forma parte de 0004 ni LAB ya entregados."


LAB_OBSERVATION = CANDIDATE + "lab-45s-observation.json"


def apply_lab_startup_observation(root, sheets, summary):
    """Separa el episodio de arranque LAB de la pantalla negra posterior de 0004."""
    report = audit.read(root, LAB_OBSERVATION)
    authority = audit.read(root, PARALLEL_QUALIFICATION)["lab_installation_authorization"]
    if (report["scope"] != "direction_aggregate_not_raw_trace"
            or report["version"] != authority["version"] or report["archive_sha256"] != authority["sha256"]
            or report["scenario"] != "startup_buffering_before_playing"
            or (report["seconds"], report["events"], report["hls_attempts"], report["buffering_events"]) != (45, 122, 6, 43)
            or report["maximum_buffer_percent_each_attempt"] != [33] * report["hls_attempts"]
            or report["stopped_transitions"] + report["unfinished_attempts"] != report["hls_attempts"]
            or (report["stopped_transitions"], report["unfinished_attempts"]) != (5, 1)
            or report["console_connected"] is not True or report["position_advanced"] is not False
            or report["playing_events_observed"] or report["explicit_error_events_observed"]
            or report["raw_event_times_available"] is not False or report["cause"] != "unverified"
            or report["physical_acceptance"] != "not_granted"):
        raise ValueError("Unsupported LAB startup timing or acceptance assertion")
    audit.git(root, "merge-base", "--is-ancestor", report["published_ref_reported_by_direction"], "HEAD")

    sheets["References"]["rows"].extend([
        ["roku_lab_reported_startup_failure", report["version"], LAB_OBSERVATION],
        ["roku_lab_reported_episode", "startup_buffering", LAB_OBSERVATION],
    ])
    deliverables = sheets["Deliverables"]["rows"]
    next(row for row in deliverables if row[0] == "XuperTV-Roku-0004-LAB-C06.zip")[
        1] = "engineering_profile_observed_startup_failure"
    sheets["Traceability Matrix"]["rows"].append([
        LAB_OBSERVATION, "EXERCISES_SCOPE", KEY, "startup_failure_reported_in_lab", LAB_OBSERVATION,
    ])
    sheets["Audit Findings"]["rows"].append([
        KEY, "LAB 2.0.154: Vivo no supera buffering inicial", "open",
        "Dirección: 45 s, 122 eventos, seis intentos HLS, 43 marcas de buffering, máximo 33%, "
        "posición sin avanzar, cinco stopped y un intento abierto. Sin playing ni error explícito.",
        LAB_OBSERVATION, "Correlacionar arma/vencimiento, stop explícito y ruta PlayUrl. "
        "No confundir los intentos de fuente con cambios de canal.",
    ])
    action = (" LAB 2.0.154 reportado en dispositivo: no empezó a reproducir, separado de la "
              "pantalla negra tras inicio en 0004. Diagnosticar por generación y origen del stop. "
              "Causa sin confirmar; no se concede aceptación.")
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += action
    task[20] += " | " + LAB_OBSERVATION
    backlog = sheets["Product Backlog"]
    next(row for row in backlog["rows"] if row[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] += action
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + LAB_OBSERVATION
    rtm[12] += action
    summary["parallel_qualification"].update(engineering_native_results=1, engineering_native_accepted=0)


LAB_CONTINUITY = CANDIDATE + "lab-90s-observation.json"


def apply_lab_continuity_observation(root, sheets, summary):
    """Acredita la ventana manual sin aprobar automatización, cambios de canal o C06."""
    report = audit.read(root, LAB_CONTINUITY)
    authority = audit.read(root, PARALLEL_QUALIFICATION)["lab_installation_authorization"]
    if (report["scope"] != "direction_audiovisual_observation_with_report_summary"
            or report["version"] != authority["version"] or report["archive_sha256"] != authority["sha256"]
            or report["scenario"] != "uninterrupted_live_observed"
            or (report["seconds"], report["sample_count"]) != (90, 90)
            or report["picture_observed"] is not True or report["audio_observed"] is not True
            or any(report[key] is not False for key in ("interruption_observed", "channel_change_observed",
                   "monitor_interrupted", "console_connected", "watchdog_fix_in_installed_profile"))
            or (report["console_events"], report["console_timeline_events"], report["junit_tests"]) != (0, 0, 0)
            or report["continuity_disposition"] != "positive_observation_within_interval"
            or report["automated_acceptance"] != "not_adjudicated" or report["cause"] != "unverified"):
        raise ValueError("Unsupported LAB continuity or console scope")
    refs = sheets["References"]["rows"]
    refs.extend([
        ["roku_lab_positive_manual_continuity", "90 s | imagen y audio | un solo canal", LAB_CONTINUITY],
        ["roku_lab_reported_episode", "manual_continuity", LAB_CONTINUITY],
        ["roku_lab_console_unavailable", "90 muestras | sin conexión ni eventos | 0 JUnit", LAB_CONTINUITY],
    ])
    deliverables = sheets["Deliverables"]["rows"]
    next(row for row in deliverables if row[0] == "XuperTV-Roku-0004-LAB-C06.zip")[
        1] = "engineering_profile_mixed_physical_observations"
    sheets["Traceability Matrix"]["rows"].append([
        LAB_CONTINUITY, "EXERCISES_SCOPE", KEY, "physical_continuity_observed_not_automated", LAB_CONTINUITY,
    ])
    sheets["Audit Findings"]["rows"].append([
        KEY, "LAB 2.0.154: captura BrightScript no disponible en segunda corrida", "open",
        "Dirección observó imagen y audio continuos durante 90 s de un canal; monitor no interrumpido, "
        "90 muestras, sin conexión de consola, sin eventos y sin casos JUnit. "
        "No se establece causa de la indisponibilidad.",
        LAB_CONTINUITY, "Separar un nuevo contraste de conexión de la evidencia audiovisual. "
        "No atribuir el resultado al cambio de temporizador, que no está instalado.",
    ])
    action = (" Segunda corrida LAB: continuidad manual positiva de 90 s en un canal; sin consola "
              "ni JUnit ejecutado. Se conserva el fallo anterior de arranque. "
              "No se acredita cambio de canal, aprobación automatizada ni C06.")
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += action
    task[20] += " | " + LAB_CONTINUITY
    backlog = sheets["Product Backlog"]
    next(row for row in backlog["rows"] if row[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] += action
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + LAB_CONTINUITY
    rtm[12] += action
    summary["parallel_qualification"].update(engineering_native_results=2, engineering_native_accepted=0,
                                             manual_continuity_windows=1, console_unavailable_reports=1)


LAB_CHANNEL_SWITCH = CANDIDATE + "lab-channel-switch-observation.json"


def apply_lab_channel_switch(root, sheets, summary):
    """Adjudica señales acotadas sin atribuir automáticamente los reintentos."""
    report = audit.read(root, LAB_CHANNEL_SWITCH)
    authority = audit.read(root, PARALLEL_QUALIFICATION)["lab_installation_authorization"]
    later = [(item["attempt"], item["buffer_percent"], item["position_s"], item["last_state"])
             for item in report["after_playing"]]
    if (report["version"] != authority["version"] or report["archive_sha256"] != authority["sha256"]
            or report["scope"] != "direction_lab_aggregate_after_manual_channel_changes"
            or (report["seconds"], report["events_brightscript"]) != (30, 139)
            or report["manual_channel_changes_occurred"] is not True
            or report["black_screen_after_channel_change"] is not True
            or report["console_connected"] is not True
            or any(report[key] is not False for key in ("monitor_interrupted", "per_attempt_trigger_known",
                   "time_aligned_raw_events_available", "watchdog_fix_in_installed_profile"))
            or report["reported_playing"] != {"attempt": 14, "position_start_s": 61, "position_end_s": 82}
            or later != [(15, 100, 0, "stopped"), (16, 33, None, "stopped"), (17, 13, None, "stopped"),
                         (18, 97, 0, "stopped"), (19, 33, None, "unfinished")]
            or report["successful_download_events"] != 7 or report["explicit_video_errors_observed"] != 0
            or report["automated_acceptance"] != "not_adjudicated"):
        raise ValueError("Unsupported LAB channel switch scope")
    sheets["References"]["rows"].extend([
        ["roku_lab_reported_episode", "channel_switch", LAB_CHANNEL_SWITCH],
        ["roku_lab_buffered_without_playing", "97% y 100% | posición cero", LAB_CHANNEL_SWITCH],
    ])
    sheets["Traceability Matrix"]["rows"].append([
        LAB_CHANNEL_SWITCH, "EXERCISES_SCOPE", KEY, "channel_switch_playing_not_established", LAB_CHANNEL_SWITCH,
    ])
    sheets["Audit Findings"]["rows"].append([
        KEY, "LAB 2.0.154: cambio de canal con buffering sin playing", "open",
        "Intento 14 avanzó de 61 a 82 s. Tras cambios manuales, los intentos 15–19 no acreditaron "
        "playing; 97% y 100% con posición cero. Siete descargas con código 0 no acreditan decodificación.",
        LAB_CHANNEL_SWITCH, "Conservar relojes de intento y captura; no clasificar las cinco "
        "aperturas como reintentos automáticos ni adjudicar causa física.",
    ])
    action = (" Tercera corrida LAB: fallo de transición tras cambios manuales, con buffering "
              "alto sin playing. No prueba quién originó cada apertura ni la eficacia física "
              "de las correcciones locales.")
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += action
    task[20] += " | " + LAB_CHANNEL_SWITCH
    backlog = sheets["Product Backlog"]
    next(row for row in backlog["rows"] if row[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] += action
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + LAB_CHANNEL_SWITCH
    rtm[12] += action
    summary["parallel_qualification"].update(engineering_native_results=3, engineering_native_accepted=0)


CONSOLIDATED = ".agents/workspace/product-characterization/runs/coord-roku-only-0005/"
CONSOLIDATED_RECEIPT = CONSOLIDATED + "receipt.json"


def apply_consolidated_0005(root, sheets, summary):
    """Registra el nuevo ZIP sin transferir observaciones de 0004 o LAB."""
    data = audit.read(root, CONSOLIDATED_RECEIPT)
    native_entry = audit.read(root, "tests/roku/native/packages.json")["2.0.55"]
    proof = audit.read(root, native_entry["proof_path"])
    audit.git(root, "merge-base", "--is-ancestor", native_entry["receipt_revision"], "HEAD")
    if (data["version"] != "2.0.55" or native_entry["name"] != data["name"]
            or data["source_revision"] != native_entry["revision"]
            or data["source_revision"] != proof["source_revision"]
            or data["sha256"] != native_entry["sha256"] or data["sha256"] != proof["candidate_sha256"]
            or data["bytes"] != proof["candidate_bytes"] or len(proof["files"]) != 69
            or data["reproducible_builds"] != 2 or data["library_roundtrip_verified"] is not True
            or data["physical"] != "NOT_RUN" or data["installed"] is not False
            or data["directed_added_to_current"] is not False
            or data["prior_physical_results_carried_over"] is not False
            or data["underlying_regression_pass"] != 362 or proof["compiler_diagnostics"] != 0):
        raise ValueError("Incomplete or overclaimed Roku-only 0005 evidence")
    suites = {"catalog": 31, "hls": 35, "master_handoff": 10, "parser": 6, "position_owner": 6,
              "proxy_owner": 7, "startup-routing": 34, "transition": 18, "transport": 9,
              "vod_live_owner": 5, "watch": 6}
    if set(data["directed_assertions"]) != set(suites):
        raise ValueError("Wrong Roku-only 0005 suite population")
    for name, expected in suites.items():
        got = data["directed_assertions"][name]
        raw = (root / (CONSOLIDATED + name + ".pass.log")).read_bytes()
        if (got != {"passed": expected, "sha256": audit.digest(raw)}
                or len(raw.splitlines()) != expected or not all(line.startswith(b"PASS ") for line in raw.splitlines())):
            raise ValueError("Changed Roku-only 0005 local evidence")

    sheets["References"]["rows"].extend([
        ["roku_only_candidate_delivered", data["name"], CONSOLIDATED_RECEIPT],
        ["roku_only_0005_physical_pending", data["version"], CONSOLIDATED_RECEIPT],
    ])
    sheets["Deliverables"]["rows"].append([
        data["name"], "production_candidate_ready_not_run", data["source_revision"],
        CONSOLIDATED_RECEIPT, "product_candidate",
    ])
    locator = "Library:" + data["archive_library_file_id"]
    sheets["Evidence Register"]["rows"].append([
        TASK, data["name"], locator, data["sha256"], data["bytes"], "XPR-COORD-01",
        data["source_revision"], "available", "custody_verified", "product_candidate_prepared", CONSOLIDATED_RECEIPT,
    ])
    sheets["Traceability Matrix"]["rows"].append([
        locator, "EXERCISES_SCOPE", KEY, "production_candidate_physical_not_run", CONSOLIDATED_RECEIPT,
    ])
    action = (" 0005 2.0.55 consolidado y disponible para cualificación separada. "
              "Contrastar fuentes autorizadas que funcionaron o fallaron, transición manual y Live→VOD. "
              "No transfiere resultados de 0004 ni LAB; 0004 sigue como referencia de reversión.")
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += action
    task[20] += " | " + CONSOLIDATED_RECEIPT
    backlog = sheets["Product Backlog"]
    next(row for row in backlog["rows"] if row[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] += action
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + CONSOLIDATED_RECEIPT
    rtm[12] += action
    summary["roku_only_candidate"]["delivered"] = 5
    summary["roku_consolidated_0005"] = {"physical_pending": 1, "directed_local_assertions": 167,
                                         "native_accepted": 0}


CONSOLIDATED_PHYSICAL = CONSOLIDATED + "physical-preliminary.json"


def consolidated_physical_counts(report, package):
    """Valida el acta agregada sin convertirla en casos individuales."""
    counts = report["reported_counts"]
    observations = report["observations"]
    if (report["scope"] != "direction_reported_preliminary_aggregate"
            or report["version"] != package["version"]
            or report["candidate_sha256"] != package["sha256"]
            or report["authority_message"] != "Sentinel_0a554581b7148191b14402d01933ec91"
            or report["artifact_identity_authority"] != "Sentinel_7652cfbfab188191971772b75406b2d6"
            or report["installed_and_started_reported"] is not True
            or counts != {"PASS": 3, "FAIL": 5, "NOT_RUN": 3}
            or any(type(value) is not int for value in counts.values())
            or observations != {"live_playback": "failed_reported", "live_channel_switch": "failed_reported",
                                "home_tile": "not_visible_reported", "menu_relaunch": "BLOCKED",
                                "vod_qualification": "pending"}
            or report["individual_case_mapping_verified"] is not False
            or report["prior_results_carried_over"] is not False
            or report["physical_acceptance"] != "not_granted"):
        raise ValueError("Unsupported Roku-only 0005 preliminary adjudication")
    return {"reported_pass": counts["PASS"], "reported_fail": counts["FAIL"],
            "reported_not_run": counts["NOT_RUN"], "reported_total": sum(counts.values())}


def apply_consolidated_physical(root, sheets, summary):
    """Separa identidad de ZIP, ejecución física informada y aceptación."""
    report = audit.read(root, CONSOLIDATED_PHYSICAL)
    package = audit.read(root, CONSOLIDATED_RECEIPT)
    counts = consolidated_physical_counts(report, package)
    summary["roku_consolidated_0005"].update(counts)
    refs = sheets["References"]["rows"]
    refs.append(["roku_only_0005_direction_reported", "3 PASS · 5 FAIL · 3 NOT_RUN", CONSOLIDATED_PHYSICAL])
    refs.extend([f"roku_only_0005_{key}", value, CONSOLIDATED_PHYSICAL] for key, value in counts.items())
    delivered = next(row for row in sheets["Deliverables"]["rows"] if row[0] == package["name"])
    delivered[1] = "installed_physical_preliminary_fail_open"
    raw = (root / CONSOLIDATED_PHYSICAL).read_bytes()
    sheets["Evidence Register"]["rows"].append([
        TASK, "Roku-only 0005: acta física preliminar", CONSOLIDATED_PHYSICAL, audit.digest(raw), len(raw),
        "Dirección", package["source_revision"], "available", "direction_attestation",
        "physical_summary_not_individual_acceptance", CONSOLIDATED_PHYSICAL,
    ])
    sheets["Traceability Matrix"]["rows"].append([
        CONSOLIDATED_PHYSICAL, "EXERCISES_SCOPE", KEY, "physical_report_no_acceptance", CONSOLIDATED_PHYSICAL,
    ])
    sheets["Audit Findings"]["rows"].extend([
        [KEY, "0005: Vivo y cambio de canal", "open", "Dirección informó fallas de reproducción y transición.",
         CONSOLIDATED_PHYSICAL, "Contrastar fuentes Live controladas; monitorear Video, transferencia y orden de eventos."],
        [KEY, "0005: visibilidad después de Home", "open",
         "Mosaico ausente; reapertura desde el menú BLOCKED. No acredita desinstalación.",
         CONSOLIDATED_PHYSICAL, "Distinguir mosaico, primer plano, slot de desarrollo y ruta de reapertura."],
    ])
    action = (" 0005 2.0.55: Dirección verificó la identidad del ZIP e informó arranque y 11 resultados "
              "agregados, sin correspondencia individual acreditada. VOD y autonomía siguen pendientes. "
              "Separar Live, cambios de canal, visibilidad tras Home y reapertura bloqueada; sin traslado de resultados.")
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += action
    task[20] += " | " + CONSOLIDATED_PHYSICAL
    backlog = sheets["Product Backlog"]
    next(row for row in backlog["rows"] if row[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] += action
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + CONSOLIDATED_PHYSICAL
    rtm[12] += action


C06_SCOPE = "doc/project-management/planning/quality/c06-candidate-scope.json"


def apply_c06_candidate(root, sheets, summary):
    """Separa el alcance técnico del nuevo ZIP de cualquier resultado físico."""
    scope = audit.read(root, C06_SCOPE)
    revision = scope["evidence_revision"]
    audit.git(root, "merge-base", "--is-ancestor", revision, "HEAD")
    proof_path = scope["candidate_proof"]
    proof = audit.read(root, proof_path)
    reg = audit.read(root, "tests/roku/native/packages.json")["2.0.56"]
    if (scope["task"] != TASK or scope["physical_execution"] != "NOT_RUN"
            or scope["acceptance"] != "not_granted" or proof["native"] != "NOT_RUN"
            or reg["proof_path"] != proof_path or reg["revision"] != proof["source_revision"]
            or reg["sha256"] != proof["candidate_sha256"]
            or audit.git(root, "show", f"{reg['receipt_revision']}:{proof_path}")
            != (root / proof_path).read_bytes()):
        raise ValueError("Roku 0006 evidence has no supported physical disposition")
    fronts = audit.index_unique(scope["fronts"], "name")
    mapped = [item for row in fronts.values() for item in row["overlays"]]
    if len(mapped) != len(set(mapped)) or set(mapped) != set(proof["ordered_overlays"]):
        raise ValueError("Roku 0006 overlay scope does not match its build")
    for name, row in fronts.items():
        relation = "selected_in_0006_local" if row["overlays"] else "engineering_evidence_only"
        if not row["evidence"]:
            raise ValueError("Roku 0006 front has no evidence")
        for path, digest in row["evidence"].items():
            raw = audit.git(root, "show", f"{revision}:{path}")
            if audit.digest(raw) != digest or raw != (root / path).read_bytes():
                raise ValueError(f"Changed C06 local evidence: {path}")
            sheets["Traceability Matrix"]["rows"].append([path, "EXERCISES_SCOPE", KEY, relation, C06_SCOPE])
        sheets["References"]["rows"].append([relation, name, C06_SCOPE])
    text = (" 0006 construido y verificado localmente; físico NOT_RUN al entregar. "
            "Los resultados de 0005 y LAB no se transfieren.")
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += text
    task[20] += " | " + C06_SCOPE
    backlog = sheets["Product Backlog"]
    next(row for row in backlog["rows"] if row[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] += text
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + C06_SCOPE
    rtm[12] += text
    sheets["References"]["rows"].append(["roku_only_0006_physical_not_run", "2.0.56", proof_path])
    summary["roku_consolidated_0006"] = {
        "fronts_in_candidate": sum(bool(row["overlays"]) for row in fronts.values()),
        "engineering_only_fronts": sum(not row["overlays"] for row in fronts.values()),
        "physical_campaigns_not_run": 1,
    }


POST_0006 = (".agents/workspace/product-characterization/runs/"
             "coord-roku-post-0006-integration/")
POST_0006_CLASSES = {
    "integration": {"codec.json", "fmp4.json", "mixed.json", "subtitles.txt"},
    "functional_model": {"item-error.log"},
}


def c06_evidence_classes(scope, physical):
    """Clasifica expedientes por objeto probado, no por el número de aserciones."""
    followup = CONSOLIDATED.replace("coord-roku-only-0005/", "coord-roku-only-followup/")
    source = {path for front in scope["fronts"] for path in front["evidence"]}
    if len(source) != sum(len(front["evidence"]) for front in scope["fronts"]):
        raise ValueError("Repeated C06 evidence in multiple fronts")
    groups = {
        "unit": {followup + "subtitle.green.log"},
        "integration": {followup + "live-segment-origin-http.json"},
        "functional_model": {followup + name for name in (
            "layout.green.log", "live-state.green.log", "vod-tristate.green.log",
            "catalog.green.log", "lab-launch-render-replay.json", "vod-origin.green.log")}
        | {CONSOLIDATED.replace("0005/", "0006/") + "archive-regressions.log"},
    }
    flattened = [path for paths in groups.values() for path in paths]
    if set(flattened) != source or len(flattened) != len(source):
        raise ValueError("Missing or overlapping C06 evidence classification")
    if (scope["physical_execution"] != "NOT_RUN" or scope["acceptance"] != "not_granted"
            or physical["physical_acceptance"] != "not_granted"
            or physical["individual_case_mapping_verified"] is not False):
        raise ValueError("Unqualified C06 evidence cannot certify physical cases")
    return {**groups, "physical_aggregate_0005": {CONSOLIDATED_PHYSICAL}}


def apply_c06_evidence_classes(root, sheets, summary):
    """Proyecta una partición no aditiva y mantiene separado el cambio de paquete."""
    scope = audit.read(root, C06_SCOPE)
    physical = audit.read(root, CONSOLIDATED_PHYSICAL)
    classes = c06_evidence_classes(scope, physical)
    followup = audit.read(root, POST_0006 + "receipt.json")
    expected = set().union(*POST_0006_CLASSES.values())
    if (set(followup["evidence"]) != expected or
            any(followup[key] != "NOT_RUN" for key in ("physical_execution", "provider_execution"))):
        raise ValueError("Unexpected post-0006 evidence scope")
    audit.git(root, "merge-base", "--is-ancestor", followup["base_revision"], "HEAD")
    for name, checksum in followup["evidence"].items():
        if audit.digest((root / (POST_0006 + name)).read_bytes()) != checksum:
            raise ValueError(f"Post-0006 evidence bytes differ: {name}")
    for category, names in POST_0006_CLASSES.items():
        classes[category].update(POST_0006 + name for name in names)
    refs = sheets["References"]["rows"]
    for category, paths in classes.items():
        for path in sorted(paths):
            refs.append(["c06_evidence_" + category, path, path])
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[12] += (" La evidencia local de 0006 se separa en unidad, integración y conducta "
                "funcional de modelo. El acta agregada física pertenece sólo a 0005; "
                "no verifica casos individuales ni sustituye el NOT_RUN de 0006. "
                "El seguimiento local prueba MPEG-TS AVC/HEVC/AAC, variantes HLS mixtas, fMP4 "
                "por rangos y SRT por HTTP, además de callbacks tardíos de catálogo y episodios en modelo. "
                "No se ejecutaron el proveedor ni las interfaces físicas de Roku.")
    summary["c06_evidence_classification"] = {
        key: len(paths) for key, paths in classes.items()
    }


PHYSICAL_0006 = ".agents/workspace/product-characterization/runs/coord-roku-only-0006/physical-preliminary.json"


def apply_physical_0006(root, sheets, summary):
    """Incorpora un acta parcial sin poblar una campaña individual."""
    report = audit.read(root, PHYSICAL_0006)
    package = audit.read(root, "tests/roku/native/packages.json")["2.0.56"]
    if (report["message"] != "Sentinel_20bd447898208191a69704eaeb0797a0"
            or report["authority"] != "Dirección" or report["version"] != "2.0.56"
            or report["archive_sha256"] != package["sha256"]
            or report["source_revision"] != package["revision"]
            or report["scope"] != "physical_reported_partial_not_individual_cases"
            or report["individual_case_mapping_verified"] is not False
            or report["physical_acceptance"] != "not_granted"
            or report["observations"] != {
                "startup": "observed_positive", "session_reused": "observed_positive_not_renewal",
                "movie_catalog": "observed_positive", "series_catalog": "observed_positive",
                "live": "partial_sports_only_other_failures_reported", "live_switch": "failed_reported",
                "vod": "not_achieved_compatibility_unconfirmed", "home": "presence_confirmed",
                "relaunch": "confirmed", "session_retained": "confirmed_not_renewal"}
            or report["icmp"] != {
                "scope": "pc_to_roku_external_no_causality",
                "closed": {"lost": 2, "sent": 30, "average_ms": 47, "max_ms": 132},
                "attempting_playback": {"lost": 5, "sent": 30, "average_ms": 816, "max_ms": 2880}}):
        raise ValueError("Unsupported physical report for Roku 0006")
    refs = sheets["References"]["rows"]
    historical_ref, = [row for row in refs if row[0] == "roku_only_0006_physical_not_run"]
    historical_ref[0] = "roku_only_0006_preparation_not_run"
    refs.append(["roku_only_0006_physical_reported", "2.0.56", PHYSICAL_0006])
    data = (root / PHYSICAL_0006).read_bytes()
    sheets["Evidence Register"]["rows"].append([
        TASK, "Acta física parcial 0006 sin casos individuales", PHYSICAL_0006, audit.digest(data),
        len(data), "Dirección", package["revision"], "available", "direction_attestation",
        "physical_summary_not_individual_acceptance", PHYSICAL_0006,
    ])
    sheets["Traceability Matrix"]["rows"].append([
        PHYSICAL_0006, "EXERCISES_SCOPE", KEY, "physical_0006_partial_no_acceptance", PHYSICAL_0006,
    ])
    note = (" 0006: inicio, catálogos y reapertura observados; sesión reutilizada, no renovada. "
            "Vivo parcial en deportes; reproducción y cambio de canal fallidos. VOD no conseguido, "
            "compatibilidad no confirmada. ICMP PC–Roku externo sin atribución causal. "
            "Casos individuales y aceptación C06 sin acreditar.")
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += note
    task[20] += " | " + PHYSICAL_0006
    backlog = sheets["Product Backlog"]
    next(row for row in backlog["rows"] if row[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] += note
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + PHYSICAL_0006
    rtm[12] += note
    summary["roku_consolidated_0006"].update(
        physical_campaigns_not_run=0, physical_partial_reports=1,
    )

NATIVE_DIAGNOSTIC_RUN = ".agents/workspace/product-characterization/runs/coord-roku-native-diagnostics/"
QUALITY_GATE = "build/roku-only/qualification_gate.json"


def apply_native_diagnostics_cut(root, sheets, summary):
    """Vincula ingeniería verificada sin reclasificar el acta física 0006."""
    profile_path = NATIVE_DIAGNOSTIC_RUN + "profile.json"
    http_path = NATIVE_DIAGNOSTIC_RUN + "http.json"
    profile = audit.read(root, profile_path)
    http = audit.read(root, http_path)
    gate = audit.read(root, QUALITY_GATE)
    cases = http["cases"]
    if (profile["compile"] != "PASS" or profile["physical"] != "NOT_RUN"
            or profile["package_generated"] is not False or profile["observer_cases"] != 14
            or profile["model_cases"] != 14 or len(cases) != 7
            or sum(row["requests"] for row in cases) != 12 or gate["admission"] is not None
            or gate["baseline"]["version"] != "2.0.56"):
        raise ValueError("Unsupported Roku diagnostic or quality gate scope")
    summary["roku_diagnostics_source_gates"] = 1
    refs = sheets["References"]["rows"]
    refs.extend([
        ["roku_diagnostics_functional_model", "BrightScript/SceneGraph local", profile_path],
        ["roku_diagnostics_http_integration", "HTTP real loopback", http_path],
        ["roku_diagnostics_source_gate", "Liberación suspendida por Dirección", QUALITY_GATE],
    ])
    for path, disposition in ((profile_path, "local_functional_model"),
                              (http_path, "local_http_integration"),
                              (QUALITY_GATE, "release_suspended")):
        sheets["Traceability Matrix"]["rows"].append([path, "EXERCISES_SCOPE", KEY, disposition, path])
    note = (" Diagnóstico nativo en Ajustes verificado en fuentes: modelo BrightScript y HTTP "
            "real en poblaciones separadas, sin aceptación nativa. Gate activo: 0006 se conserva, "
            "sin nuevos ZIP/LAB ni solicitudes físicas hasta autorización de Dirección.")
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + profile_path + " | " + http_path + " | " + QUALITY_GATE
    rtm[12] += note
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += note
    task[20] += " | " + QUALITY_GATE
    backlog = sheets["Product Backlog"]
    next(row for row in backlog["rows"] if row[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] += note


C06_ALIASES = "doc/project-management/planning/quality/c06-component-aliases.json"


def checked_component_aliases(root, record):
    """Comprueba identidades de ruta; no modifica resultados o fuentes históricas."""
    from pathlib import PurePosixPath

    base = record["baseline"]
    audit.git(root, "merge-base", "--is-ancestor", base, "HEAD")
    if record["scope"] != "rename_only_not_behavior":
        raise ValueError("Component aliases cannot transfer acceptance")
    components = audit.index_unique(record["components"], "new")
    if not components or len({row["old"] for row in components.values()}) != len(components):
        raise ValueError("Duplicate component alias")
    prefix = "XuperTV Roku vmanguangua fixed/"
    for new, row in components.items():
        old, xml, revision = row["old"], row["xml"], row["verified_revision"]
        paths = (old, new, xml)
        if (len(set(paths)) != 3 or any(not p.startswith(prefix + "components/Tasks/")
                or PurePosixPath(p).as_posix() != p or ".." in PurePosixPath(p).parts
                for p in paths) or old in components):
            raise ValueError("Unsafe or ambiguous component alias")
        old_bytes = audit.git(root, "show", f"{base}:{old}")
        original_xml = audit.git(root, "show", f"{base}:{xml}")
        old_uri, new_uri = [("pkg:/" + p.removeprefix(prefix)).encode() for p in (old, new)]
        if original_xml.count(old_uri) != 1 or new_uri in original_xml:
            raise ValueError("Wrong historical component consumer")
        if revision:
            audit.git(root, "merge-base", "--is-ancestor", base, revision)
            audit.git(root, "merge-base", "--is-ancestor", revision, "HEAD")
            if (audit.git(root, "show", f"{revision}:{new}") != old_bytes
                    or audit.git(root, "show", f"{revision}:{xml}")
                    != original_xml.replace(old_uri, new_uri)
                    or audit.git(root, "ls-tree", "-r", "--name-only", revision, "--", old)):
                raise ValueError("Verified rename does not preserve source or consumer identity")
        yield new, old, xml, revision


def apply_component_aliases(root, sheets, summary):
    """Proyecta cambios previstos y verificados, sin sumar cobertura."""
    aliases = list(checked_component_aliases(root, audit.read(root, C06_ALIASES)))
    for new, old, xml, revision in aliases:
        category = "c06_component_rename_verified" if revision else "c06_component_rename_planned"
        source = f"{revision}:{xml}" if revision else "sin archivo nuevo verificado"
        sheets["References"]["rows"].append([category, f"{new} → {old} | {source}", C06_ALIASES])
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[12] += (" Alias de componentes no aditivos en Referencias. ProbeTask: selección de "
                "variante/origen; ManifestProxy: ventana HLS y segmentos; XuperTask: transporte "
                "controlado de Portal; SrtTask: análisis de marcas y SRT por "
                "HTTP loopback. La evidencia del entorno no acredita reproducción física.")
    import project_management_runtime_moves as runtime_moves

    extension = runtime_moves.verified_new_routes(root, [entry for entry in aliases if entry[-1]])
    for old, new in sorted(extension.items()):
        sheets["References"]["rows"].append([
            "c06_runtime_route_rename_verified", f"{new} → {old} | {runtime_moves.MOVE_REVISION}",
            runtime_moves.MOVES,
        ])
    if extension:
        rtm[12] += (" 15 rutas adicionales con identidad de bytes y referencias XML verificadas "
                    "contra el commit de traslado. No se agregan casos ni se acredita aceptación.")
    summary["roku_additional_runtime_route_moves"] = len(extension)
    proof = ".agents/workspace/product-characterization/runs/coord-roku-semantic-tasks/profile.json"
    results = audit.read(root, proof)
    verified = sum(bool(revision) for _, _, _, revision in aliases)
    if results["renamed_files"] != verified or results["physical"] != "NOT_RUN" or results["package_generated"] is not False:
        raise ValueError("Unsupported semantic migration evidence")
    rtm[10] += " | " + proof
    sheets["Traceability Matrix"]["rows"].append([
        proof, "EXERCISES_SCOPE", KEY, "offline_component_rename_characterization", proof])
    verified = sum(bool(revision) for _, _, _, revision in aliases)
    summary["c06_component_aliases"] = {"planned": len(aliases) - verified, "verified": verified}



def apply_product_identity(root, sheets, summary):
    """Vincula la migración de identidad sin transferir aceptación física."""
    import project_management_runtime_moves as runtime_moves

    proof = ".agents/workspace/product-characterization/runs/coord-roku-product-identity/profile.json"
    record = audit.read(root, proof)
    checkout = record["checkout"]
    moved = checkout["revision"]
    historical = "XuperTV Roku vmanguangua fixed"
    active = "xupertv-roku"
    if (record["version"] != {"title": "XuperTV", "major_version": "2",
                             "minor_version": "0", "build_version": "56"}
            or record["physical"] != "NOT_RUN" or record["package_generated"] is not False
            or record["compile"] != "PASS" or checkout["moved_files"] != 79):
        raise ValueError("Unsupported identity migration evidence")
    audit.git(root, "merge-base", "--is-ancestor", moved, "HEAD")
    files = audit.git(root, "ls-tree", "-r", "--name-only", "-z", moved, "--", active)
    files = [path for path in files.decode().split("\0") if path]
    old = audit.git(root, "ls-tree", "-r", "--name-only", "-z", moved + "^", "--", historical)
    expected = {p.removeprefix(historical + "/") for p in old.decode().split("\0") if p}
    allow = runtime_moves.visual_identity(root)
    receipt = runtime_moves.IDENTITY_RECEIPT_REVISION
    identity = audit.git(root, "rev-parse", receipt + "^").decode().strip()
    parent = audit.git(root, "rev-parse", identity + "^").decode().strip()
    audit.git(root, "merge-base", "--is-ancestor", receipt, "HEAD")
    if parent != moved:
        raise ValueError("Identity change must follow the historical root move")
    delta = audit.git(root, "diff", "--name-only", "-z", moved, identity, "--", active)
    expected_delta = {f"{active}/{relative}" for relative in allow.keys() | set(checkout["added"])}
    if set(filter(None, delta.decode().split("\0"))) != expected_delta:
        raise ValueError("Identity migration source delta differs from its receipt")
    if {p.removeprefix(active + "/") for p in files} != expected or len(files) != 79:
        raise ValueError("Root move must preserve the historical source inventory")
    for relative, pair in allow.items():
        logical = active + "/" + relative
        if (relative not in expected
                or audit.digest(audit.git(root, "show", f"{moved}:{logical}")) != pair["before"]
                or audit.digest(audit.git(root, "show", f"{identity}:{logical}"))
                != pair["after"]):
            raise ValueError(f"Identity source hash differs: {relative}")
    if audit.digest(audit.git(root, "show", f"{identity}:{active}/NOTICE.txt")) != record["notice_sha256"]:
        raise ValueError("Historical product attribution changed")
    sheets["References"]["rows"].append(["roku_product_identity_source", "XuperTV 2.0.56 / xupertv-roku", proof])
    sheets["Traceability Matrix"]["rows"].append([
        proof, "EXERCISES_SCOPE", KEY, "identity_source_only_not_physical_acceptance", proof,
    ])
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + proof
    rtm[12] += " Raíz xupertv-roku e identidad visible verificadas en fuentes; no se emite candidato."
    summary["roku_identity_source_records"] = 1



def apply_build_architecture(root, sheets, summary):
    """Conserva compilación, inventario y liberación como hechos separados."""
    run = ".agents/workspace/product-characterization/runs/coord-roku-build-architecture/"
    compile_receipt = run + "node-compile.json"
    inventory_receipt = run + "active-inventory.json"
    profile = audit.read(root, compile_receipt)
    inventory = audit.read(root, inventory_receipt)
    audit.git(root, "merge-base", "--is-ancestor", inventory["revision"], "HEAD")
    expected = audit.git(root, "ls-tree", "-r", "--name-only", "-z", inventory["revision"], "--", "build/")
    files = {row["path"] for row in inventory["entries"] if row["presence"] == "tracked_at_revision"}
    if (files != {name for name in expected.decode().split("\0") if name}
            or profile["compile"] != "PASS" or profile["physical"] != "NOT_RUN"
            or any(profile[key] is not False for key in ("package_generated", "staging_written", "deploy"))
            or profile["lock_sha256"] != audit.digest((root / "build/toolchain/bsc/package-lock.json").read_bytes())):
        raise ValueError("Incorrect build architecture receipt or qualification scope")
    sheets["References"]["rows"].extend([
        ["roku_node_source_compile", "Node 22.16.0 / BSC 0.73.9, sin empaquetado", compile_receipt],
        ["roku_build_inventory_snapshot", "Clasificación de construcción por revisión", inventory_receipt],
    ])
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + compile_receipt + " | " + inventory_receipt
    rtm[12] += (" Validación con Node/BSC, sin Python en el runtime. "
                "Compilación e inventario no admiten liberación ni reemplazan pruebas BrightScript.")
    summary["roku_source_compile_control"] = 1



def apply_runtime_semantic_result(root, sheets, summary):
    """Registra administración de rutas y corrección sin sumar campañas."""
    run = ".agents/workspace/product-characterization/runs/coord-roku-runtime-semantic/"
    source = run + "hls-migration.json"
    proof = audit.read(root, source)
    classification = audit.read(root, run + "python-classification-aa05e97.json")
    snapshot = audit.read(root, run + "python-snapshot.json")
    if (proof["scope"] != "relocation_only_not_behavior" or proof["physical"] != "NOT_RUN"
            or proof["baseline_python"] != 60 or proof["remaining_python"] != 59
            or proof["strict_zero_pass"] is not False or len(classification["files"]) != 60
            or snapshot["python_count"] != 59 or snapshot["unexpected"] or snapshot["stale"]):
        raise ValueError("Unsupported Python runner migration")
    if (root / proof["from"]).exists() or not (root / proof["to"]).is_file():
        raise ValueError("HLS executor did not migrate")
    for label in ("positive", "negative"):
        original = (root / (run + f"hls-before-{label}.json")).read_bytes()
        after = (root / (run + f"hls-after-{label}.json")).read_bytes()
        if original != after or proof["reports"][label] != {
            "sha256": audit.digest(after), "bytes": len(after),
        }:
            raise ValueError("HLS migration changes the fixture outcome")
    callbacks = run + "runtime-regressions.log"
    lines = (root / callbacks).read_text().splitlines()
    if not {"SUMMARY red 2 PASS 2 FAIL", "SUMMARY green 4 PASS 0 FAIL",
            "SUMMARY catalogue_revisit 8 PASS 0 FAIL"} <= set(lines):
        raise ValueError("Incomplete productive callback or catalogue evidence")
    refs = sheets["References"]["rows"]
    refs.extend([
        ["roku_python_migration_snapshot", "59 rutas; inventario temporal, no cero", source],
        ["roku_current_terminal_callbacks", "RED/GREEN local en el perfil productivo", callbacks],
    ])
    for path, scope in ((source, "hls_relocation_exact"), (callbacks, "local_scenegraph_model")):
        sheets["Traceability Matrix"]["rows"].append([path, "EXERCISES_SCOPE", KEY, scope, path])
    note = (" Se verificaron 19 rutas semánticas; callbacks terminales desfasados corregidos "
            "en el perfil productivo de fuentes, no en el ZIP 0006. El catálogo reabierto "
            "conserva el dueño de su página. Traslado HLS equivalente: 59 rutas Python pendientes.")
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + source + " | " + callbacks
    rtm[12] += note
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += note
    task[20] += " | " + callbacks
    backlog = sheets["Product Backlog"]
    next(row for row in backlog["rows"] if row[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] += note
    summary["roku_legacy_python_paths"] = 59
    from project_management_runtime_moves import NAMING_RECEIPT, STRICT_TDD_RECEIPT
    from project_management_runtime_moves import CATALOG_PLAYBACK_RECEIPT, PORTAL_ROUTING_RECEIPT
    from project_management_runtime_moves import (
        CATALOG_CONTEXT_RECEIPT, DIRECT_PLAY_RECEIPT, LOCAL_CONTINUITY_RECEIPT,
        MENUS_RECOVERY_RECEIPT, PARALLEL_CONTINUITY_RECEIPT, LIVE_STATUS_NOTICE_RECEIPT, DISPLAY_MODE_OWNER_RECEIPT, ACTIVE_PROXY_HANDOFF_RECEIPT, GRID_PROBE_RESULT_RECEIPT, GRID_PROBE_DONE_RECEIPT, DETAIL_CODEC_OWNER_RECEIPT, GRID_CODEC_TIMER_RECEIPT, VALUE_SPRINT_RECEIPT, OWNED_INDEPENDENCE_RECEIPT, OWN_SPRINT_ROKU_RECEIPT, NEXT_BOUNDARIES_RECEIPT, CURRENT_SCOPE_RECEIPT, BOUNDED_COMPLETION_RECEIPT, PARALLEL_C06_RECEIPT, PUBLICATION_CONTINUITY_RECEIPT, REFERENCE_CUSTODY_RECEIPT, INTEGRAL_BACKLOG_RECEIPT, SELECTION_BOUNDARIES_RECEIPT, MODULAR_PLAYBACK_RECEIPT, SEARCH_OVERLAY_RECEIPT, VOD_CAPABILITY_PRESENTATION_RECEIPT, ATTEMPTS_AND_MEDIA_PATH_RECEIPT, RESPONSIBILITY_SPLIT_RECEIPT, P0_PLAYBACK_PORTAL_RECEIPT, PLAYBACK_BOUNDARIES_RECEIPT, PLAYER_COMPOSITION_RECEIPT, SEMANTIC_WAVE_RECEIPT,
        PAUSE_CONTINUITY_RECEIPT, SEARCH_NATIVE_RECEIPT,
    )
    if (root / NAMING_RECEIPT).is_file():
        names = audit.read(root, NAMING_RECEIPT)
        count = names["remaining_python"]
        pending = audit.read(root, "build/roku-only/node/legacy_python_snapshot.json")["paths"]
        latest = next((item for item in (LIVE_STATUS_NOTICE_RECEIPT, DISPLAY_MODE_OWNER_RECEIPT, ACTIVE_PROXY_HANDOFF_RECEIPT, GRID_PROBE_RESULT_RECEIPT, GRID_PROBE_DONE_RECEIPT, DETAIL_CODEC_OWNER_RECEIPT, GRID_CODEC_TIMER_RECEIPT, VALUE_SPRINT_RECEIPT, OWNED_INDEPENDENCE_RECEIPT, OWN_SPRINT_ROKU_RECEIPT, NEXT_BOUNDARIES_RECEIPT, CURRENT_SCOPE_RECEIPT, BOUNDED_COMPLETION_RECEIPT, PARALLEL_C06_RECEIPT, PUBLICATION_CONTINUITY_RECEIPT, REFERENCE_CUSTODY_RECEIPT, INTEGRAL_BACKLOG_RECEIPT, SELECTION_BOUNDARIES_RECEIPT, MODULAR_PLAYBACK_RECEIPT, SEARCH_OVERLAY_RECEIPT, VOD_CAPABILITY_PRESENTATION_RECEIPT, ATTEMPTS_AND_MEDIA_PATH_RECEIPT, RESPONSIBILITY_SPLIT_RECEIPT, P0_PLAYBACK_PORTAL_RECEIPT, PLAYBACK_BOUNDARIES_RECEIPT, PLAYER_COMPOSITION_RECEIPT, SEMANTIC_WAVE_RECEIPT, CATALOG_CONTEXT_RECEIPT, MENUS_RECOVERY_RECEIPT, PARALLEL_CONTINUITY_RECEIPT, PAUSE_CONTINUITY_RECEIPT, LOCAL_CONTINUITY_RECEIPT,
                                        DIRECT_PLAY_RECEIPT, SEARCH_NATIVE_RECEIPT,
                                        CATALOG_PLAYBACK_RECEIPT, PORTAL_ROUTING_RECEIPT)
                       if (root / item).is_file()), STRICT_TDD_RECEIPT)
        terminal = root / latest
        active_count = audit.read(root, latest)["remaining_python"] if terminal.is_file() else count
        if (active_count != len(pending) or count != 58 or names["physical"] != "NOT_RUN"
                or names["regression_pass"] != 362 or names["directed_green"] != 38):
            raise ValueError("Invalid naming contract or Python migration result")
        summary["roku_legacy_python_paths"] = active_count
        summary["roku_naming_contract"] = {
            "revision": names["source_revision"], "local_regressions": 362, "directed": 38,
            "physical": "NOT_RUN",
        }
        scope = (" Convención vigente: 10 scripts PascalCase y tres tipos coordinados; códigos "
                 "internos en inglés, interfaz en español y tags del proveedor intactos. "
                 "Regresión local 362/362; 38 controles dirigidos no aditivos. "
                 "Ejecutor HTTP de subtítulos reubicado sin modificar resultados: 58 rutas Python.")
        rtm[10] += " | " + NAMING_RECEIPT
        rtm[12] += scope
        task[19] += scope
        task[20] += " | " + NAMING_RECEIPT
        next(row for row in backlog["rows"] if row[0] == PBI)[
            backlog["headers"].index("PBI outstanding condition")] += scope
        refs.extend([
            ["roku_naming_contract_local", names["source_revision"], NAMING_RECEIPT],
            ["roku_remaining_python_paths", active_count, latest if terminal.is_file() else NAMING_RECEIPT],
        ])
        sheets["Traceability Matrix"]["rows"].append(
            [NAMING_RECEIPT, "EXERCISES_SCOPE", KEY, "naming_and_localized_ui_local", NAMING_RECEIPT])


def apply_scenegraph_ui(root, sheets, summary):
    """Registra el primer incremento local sin trasladar aceptación al dispositivo."""
    from project_management_runtime_moves import UI_RECEIPT
    if not (root / UI_RECEIPT).is_file():
        return
    proof = audit.read(root, UI_RECEIPT)
    if (proof["scope"] != "local_bright_script_scenegraph_model"
            or proof["physical"] != "NOT_RUN" or proof["package_generated"] is not False
            or proof["directed_pass"] != {"catalog": 12, "focus": 8, "playback": 10}
            or proof["core_regression_pass"] != 362):
        raise ValueError("SceneGraph UI evidence exceeds its verified scope")
    folder = (root / UI_RECEIPT).parent
    expected = {
        "catalog-green.log": (12, 0), "catalog-red.log": (0, 4),
        "playback-ui-green.log": (10, 0), "playback-ui-red.log": (4, 6),
        "search-focus-green.log": (8, 0), "search-focus-red.log": (0, 8),
        "regression-summary.log": (362, 0),
    }
    if not expected.keys() <= proof["evidence"].keys():
        raise ValueError("SceneGraph UI evidence is incomplete")
    for name, counts in expected.items():
        lines = (folder / name).read_text().splitlines()
        observed = tuple(sum(line.startswith(mark) for line in lines)
                         for mark in ("PASS ", "FAIL "))
        if observed != counts:
            raise ValueError(f"Unexpected UI verification population: {name}")
    note = (" Interfaz SceneGraph: indicador nativo de carga, buffering y errores; "
            "el fin tardío no oculta la reproducción actual. Catálogo: mensaje depurado "
            "y filas válidas conservadas. Sólo el teclado vigente devuelve el foco. "
            "30 comprobaciones dirigidas no aditivas y 362 regresiones locales; "
            "sin aceptación física. Pendientes diálogo accionable, recuperación, "
            "progreso real y observación de navegación en hardware.")
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + UI_RECEIPT
    rtm[12] += note
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += note
    task[20] += " | " + UI_RECEIPT
    backlog = sheets["Product Backlog"]
    next(row for row in backlog["rows"] if row[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] += note
    sheets["References"]["rows"].append(
        ["roku_scenegraph_ui_local", proof["source_revision"], UI_RECEIPT])
    sheets["Traceability Matrix"]["rows"].append(
        [UI_RECEIPT, "EXERCISES_SCOPE", KEY, proof["scope"], UI_RECEIPT])
    summary["roku_scenegraph_ui_local"] = 1


def apply_strict_tdd(root, sheets, summary):
    """Incorpora resultados locales sin modificar la campaña física ni C06."""
    from project_management_runtime_moves import STRICT_TDD_RECEIPT, UI_RECEIPT, check_strict_tdd
    if not (root / STRICT_TDD_RECEIPT).is_file():
        return
    receipt = audit.read(root, STRICT_TDD_RECEIPT)
    check_strict_tdd(root, receipt, audit.read(root, UI_RECEIPT)["source_revision"])
    count = len(receipt["scopes"])
    labels = "; ".join(item["label"] for item in receipt["scopes"])
    note = (f" TDD local después de ccc3dac: {labels}. Doce módulos source/ en PascalCase. "
            "El acceso sigue siendo automático; no se agregan formularios ni solicitudes de credenciales. "
            "C06 abierta: falta cualificación física; no se emite 0007 ni LAB.")
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + STRICT_TDD_RECEIPT
    rtm[12] += note
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += note
    task[20] += " | " + STRICT_TDD_RECEIPT
    backlog = sheets["Product Backlog"]
    next(row for row in backlog["rows"] if row[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] += note
    refs = sheets["References"]["rows"]
    trace = sheets["Traceability Matrix"]["rows"]
    for item in receipt["scopes"]:
        refs.append(["roku_strict_tdd_local", item["scope"], STRICT_TDD_RECEIPT])
        trace.append([item["green"]["path"], "EXERCISES_SCOPE", KEY,
                      "strict_tdd_local", STRICT_TDD_RECEIPT])
    summary["roku_strict_tdd_local"] = count


def apply_portal_routing(root, sheets, summary):
    """Expone el avance local sin acreditar red externa ni reproducción."""
    from project_management_runtime_moves import PORTAL_ROUTING_RECEIPT, STRICT_TDD_RECEIPT
    from project_management_runtime_moves import check_strict_tdd
    locator = PORTAL_ROUTING_RECEIPT
    if not (root / locator).is_file():
        return
    receipt = audit.read(root, locator)
    prior = audit.read(root, STRICT_TDD_RECEIPT)["source_revision"]
    check_strict_tdd(root, receipt, prior, locator)
    report = audit.read(root, str(Path(locator).with_name("network-scope.json")))
    if (report != {"default_routes": 10, "candidate_only": 2, "provider_live": "NOT_RUN",
                   "dns_live": "NOT_RUN", "physical": "NOT_RUN"}):
        raise ValueError("Portal routing report exceeds validated scope")
    count = len(receipt["scopes"])
    summary["roku_portal_routing_local"] = count
    note = (f" {count} comportamientos Portal/catálogo/Ajustes verificados mediante TDD local. "
            "Inventario PortalCore: 10 rutas predeterminadas más 2 candidatas sin habilitar "
            "de forma predeterminada. Rechazo no se reintenta; fallas transitorias tienen "
            "límite. Ajustes muestra el indicador guardado por Roku, no acredita DNS, acceso "
            "al proveedor ni reproducción. C06 abierta; no hay prueba contra servicio real.")
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + locator
    rtm[12] += note
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += note
    task[20] += " | " + locator
    backlog = sheets["Product Backlog"]
    next(row for row in backlog["rows"] if row[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] += note
    for spec in receipt["scopes"]:
        sheets["References"]["rows"].append(["roku_portal_routing_local", spec["scope"], locator])
        sheets["Traceability Matrix"]["rows"].append(
            [spec["green"]["path"], "EXERCISES_SCOPE", KEY, "portal_controlled_transport", locator])


def apply_catalog_playback(root, sheets, summary):
    """Extiende C06 con el corte local de catálogo y controles Roku."""
    from project_management_runtime_moves import CATALOG_PLAYBACK_RECEIPT, PORTAL_ROUTING_RECEIPT
    from project_management_runtime_moves import check_strict_tdd
    locator = CATALOG_PLAYBACK_RECEIPT
    if not (root / locator).is_file():
        return
    receipt = audit.read(root, locator)
    check_strict_tdd(root, receipt, audit.read(root, PORTAL_ROUTING_RECEIPT)["source_revision"], locator)
    count = len(receipt["scopes"])
    scope = (" Catálogo VOD sin duplicados y sin avance automático ante una página sin filas nuevas. "
             "Se cercan errores Live y respuestas de episodios retiradas. Video descarta avisos de "
             "nodos retirados; Ajustes respeta la desactivación del Bridge opcional. "
             "Una lista Portal nula no habilita valores predeterminados. Pruebas locales; "
             "no se acredita reproducción física ni disponibilidad del Portal.")
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + locator
    rtm[12] += scope
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += scope
    task[20] += " | " + locator
    for case in receipt["scopes"]:
        sheets["References"]["rows"].append(["roku_catalog_playback_local", case["scope"], locator])
        sheets["Traceability Matrix"]["rows"].append(
            [case["green"]["path"], "EXERCISES_SCOPE", KEY, "catalog_playback_tdd_local", locator])
    summary["roku_catalog_playback_local"] = count


def apply_search_native(root, sheets, summary):
    """Proyecta evidencia local sin declarar cualificación Windows ni Roku."""
    from project_management_runtime_moves import SEARCH_NATIVE_RECEIPT, CATALOG_PLAYBACK_RECEIPT
    from project_management_runtime_moves import check_strict_tdd
    locator = SEARCH_NATIVE_RECEIPT
    if not (root / locator).is_file():
        return
    receipt = audit.read(root, locator)
    check_strict_tdd(root, receipt, audit.read(root, CATALOG_PLAYBACK_RECEIPT)["source_revision"], locator)
    compatibility = audit.read(root, str(Path(locator).with_name("git-checkout-case.json")))
    if (compatibility["ok"] is not True or compatibility["windows_native"] != "NOT_RUN"
            or compatibility["revision"] != receipt["source_revision"]):
        raise ValueError("Git checkout scope must be locally verified without Windows qualification")
    scope = (" Búsqueda conserva su propietario y la sección anterior al cancelar. "
             "Episodios se consumen una vez; buffering obsoleto no reinicia. "
             "El salto temporal en VOD corto no emite posiciones negativas. "
             "Git verificado localmente con controles de capitalización y renombre en dos pasos. "
             "Windows nativo, Portal real y Roku físico siguen NOT_RUN.")
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + locator
    rtm[12] += scope
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += scope
    task[20] += " | " + locator
    for item in receipt["scopes"]:
        sheets["References"]["rows"].append(["roku_search_native_local", item["scope"], locator])
        sheets["Traceability Matrix"]["rows"].append(
            [item["green"]["path"], "EXERCISES_SCOPE", KEY, "search_native_tdd_local", locator])
    summary["roku_search_native_local"] = len(receipt["scopes"])


def apply_direct_play(root, sheets, summary):
    """Proyecta los casos locales sin modificar resultados de Roku 0006."""
    from project_management_runtime_moves import DIRECT_PLAY_RECEIPT, check_direct_play_outcomes

    if not (root / DIRECT_PLAY_RECEIPT).is_file():
        return
    receipt = audit.read(root, DIRECT_PLAY_RECEIPT)
    cases = check_direct_play_outcomes(root, receipt)
    note = (" DirectPlay local: clasificación progresiva MP4/TS separada de HLS; "
            "los segmentos HLS pueden ser TS o fMP4. El transporte HTTP y la decodificación "
            "AVC/AAC sintética pasaron con FFmpeg solamente en laboratorio. "
            "La selección BrightScript conserva fuentes indeterminadas y no hereda encabezados "
            "del intento anterior. No se acredita render, CDN real ni compatibilidad física.")
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + DIRECT_PLAY_RECEIPT
    rtm[12] += note
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += note
    task[20] += " | " + DIRECT_PLAY_RECEIPT
    backlog = sheets["Product Backlog"]
    next(row for row in backlog["rows"] if row[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] += note
    for item in receipt["scopes"]:
        sheets["References"]["rows"].append(["roku_direct_play_tdd", item["scope"], DIRECT_PLAY_RECEIPT])
        sheets["Traceability Matrix"]["rows"].append(
            [item["green"]["path"], "EXERCISES_SCOPE", KEY, "direct_play_tdd_local", DIRECT_PLAY_RECEIPT])
    sheets["References"]["rows"].append(["roku_direct_play_tdd", "vod_unknown_capability", DIRECT_PLAY_RECEIPT])
    sheets["Traceability Matrix"]["rows"].append([
        receipt["vod_unknown"]["green_path"], "EXERCISES_SCOPE", KEY,
        "direct_play_tdd_local", DIRECT_PLAY_RECEIPT])
    loopback_locator = str(Path(DIRECT_PLAY_RECEIPT).with_name("media-loopback.json"))
    for case in cases:
        sheets["References"]["rows"].append(["roku_direct_play_loopback", case["transport"], loopback_locator])
        sheets["Traceability Matrix"]["rows"].append(
            [loopback_locator + "#" + case["transport"], "EXERCISES_SCOPE",
             KEY, "direct_play_http_local", loopback_locator])
    summary["roku_direct_play_tdd"] = len(receipt["scopes"]) + 1
    summary["roku_direct_play_loopback"] = len(cases)

def apply_local_continuity(root, sheets, summary):
    """Muestra alcance local sin recalificar el candidato físico."""
    from project_management_runtime_moves import LOCAL_CONTINUITY_RECEIPT

    locator = LOCAL_CONTINUITY_RECEIPT
    if not (root / locator).is_file():
        return
    receipt = audit.read(root, locator)
    note = (" C06 local: Ajustes no confirma borrados rechazados por el registro; un listado "
            "activo que queda vacío devuelve el foco al carril. Video ignora la pausa de "
            "contenido retirado o terminal. Se conservó el oráculo de sesión tras el traslado. "
            "No se acreditó persistencia ni reproducción en hardware.")
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + locator
    rtm[12] += note
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += note
    task[20] += " | " + locator
    backlog = sheets["Product Backlog"]
    next(row for row in backlog["rows"] if row[0] == PBI)[
        backlog["headers"].index("PBI outstanding condition")] += note
    for scope in receipt["scopes"]:
        sheets["References"]["rows"].append(["roku_local_continuity_tdd", scope["scope"], locator])
        sheets["Traceability Matrix"]["rows"].append(
            [scope["green"]["path"], "EXERCISES_SCOPE", KEY, "continuity_tdd_local", locator])
    migrated_log = str(Path(locator).with_name("session-stale.log"))
    sheets["Traceability Matrix"]["rows"].append(
        [migrated_log, "EXERCISES_SCOPE", KEY, "migrated_session_guard_local", locator])
    summary["roku_local_continuity_tdd"] = len(receipt["scopes"])

def apply_pause_continuity(root, sheets, summary):
    """Identifica el siguiente alcance local sin calificar el dispositivo."""
    from project_management_runtime_moves import PAUSE_CONTINUITY_RECEIPT

    locator = PAUSE_CONTINUITY_RECEIPT
    if not (root / locator).is_file():
        return
    receipt = audit.read(root, locator)
    note = (" C06 local: el estado vigente del reproductor tiene prioridad sobre "
            "pausa y buffering tardíos. Ajustes no toma el catálogo de Historial "
            "ni de Búsqueda. Se preservan los oráculos de los ejecutores "
            "trasladados. Las pruebas del modelo no acreditan resultados en Roku físico.")
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + locator
    rtm[12] += note
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += note
    task[20] += " | " + locator
    for scope in receipt["scopes"]:
        sheets["References"]["rows"].append(["roku_local_continuity_tdd", scope["scope"], locator])
        sheets["Traceability Matrix"]["rows"].append(
            [scope["green"]["path"], "EXERCISES_SCOPE", KEY, "continuity_tdd_local", locator])
    for migration in receipt["migrations"]:
        log = str(Path(locator).with_name(migration["log_stem"] + ".log"))
        sheets["Traceability Matrix"]["rows"].append(
            [log, "EXERCISES_SCOPE", KEY, "migrated_session_guard_local", locator])
    summary["roku_local_continuity_tdd"] = summary.get("roku_local_continuity_tdd", 0) + len(receipt["scopes"])

def apply_parallel_continuity(root, sheets, summary):
    """Extiende la evidencia de C06 sin autorizar entrega física."""
    from project_management_runtime_moves import SUBTITLE_DELAY_START_RECEIPT
    from project_management_runtime_moves import (
        CATALOG_CONTEXT_RECEIPT, MENUS_RECOVERY_RECEIPT, PARALLEL_CONTINUITY_RECEIPT, LIVE_STATUS_NOTICE_RECEIPT, DISPLAY_MODE_OWNER_RECEIPT, ACTIVE_PROXY_HANDOFF_RECEIPT, GRID_PROBE_RESULT_RECEIPT, GRID_PROBE_DONE_RECEIPT, DETAIL_CODEC_OWNER_RECEIPT, GRID_CODEC_TIMER_RECEIPT, VALUE_SPRINT_RECEIPT, OWNED_INDEPENDENCE_RECEIPT, OWN_SPRINT_ROKU_RECEIPT, NEXT_BOUNDARIES_RECEIPT, CURRENT_SCOPE_RECEIPT, BOUNDED_COMPLETION_RECEIPT, PARALLEL_C06_RECEIPT, PUBLICATION_CONTINUITY_RECEIPT, REFERENCE_CUSTODY_RECEIPT, INTEGRAL_BACKLOG_RECEIPT, SELECTION_BOUNDARIES_RECEIPT, MODULAR_PLAYBACK_RECEIPT, SEARCH_OVERLAY_RECEIPT, VOD_CAPABILITY_PRESENTATION_RECEIPT, ATTEMPTS_AND_MEDIA_PATH_RECEIPT, RESPONSIBILITY_SPLIT_RECEIPT, P0_PLAYBACK_PORTAL_RECEIPT, PLAYBACK_BOUNDARIES_RECEIPT, PLAYER_COMPOSITION_RECEIPT, SEMANTIC_WAVE_RECEIPT,
    )

    updates = (
        (PARALLEL_CONTINUITY_RECEIPT,
         " C06 local: playing atrasado no consume un salto VOD; el reloj SRT "
         "mantiene fracciones. Ajustes retira su prueba de Puente al salir "
         "y un temporizador ajeno no inicia registro. Sin cualificación física."),
        (MENUS_RECOVERY_RECEIPT,
         " C06 local: buffering duplicado no aplaza el watchdog. El aviso de "
         "VOD actúa sólo si es el vigente; el nuevo plazo de Portal tiene "
         "temporizador propio. Sin cualificación física."),
        (CATALOG_CONTEXT_RECEIPT,
         " C06 local: menús y tareas de catálogo validan dueño, sección y "
         "contexto vigente. Live prueba otra fuente si la ventana inicial "
         "queda vacía; seek no actúa tras salir de VOD. Los ejecutores "
         "históricos trasladados conservan perfiles y resultados. "
         "Sin cualificación física."),
        (SEMANTIC_WAVE_RECEIPT,
         " C06 local: catálogo separado de compatibilidad por episodio; "
         "se retiraron datos privados del diagnóstico y el ejemplo fijo "
         "de Puente. Se caracteriza el tema, flags y separación del inventario de Portal. "
         "Se valida la lista de subtítulos antes de confirmar y no se infiere HEVC por error genérico. "
         "Sin aceptación física."),
        (PLAYER_COMPOSITION_RECEIPT,
         " C06 local: no saltar portadas con eventos tardíos ni repetir pistas "
         "nativas de subtítulos. Se recupera caché VOD malformada y un indicio viejo "
         "ya no dispara avisos previos de películas o episodios. El reloj, "
         "Favoritos y guía Live conservan conducta. Ejecutor de tareas "
         "reubicado con cinco controles HTTP equivalentes. Sin aceptación física."),
        (PLAYBACK_BOUNDARIES_RECEIPT,
         " C06 local: al limpiar Video el formato de audio vuelve a desconocido. "
         "El proxy conserva su conexión loopback y ya no depende del tema. "
         "Se verifican ambos imports del reloj. Sin aceptación física."),
        (P0_PLAYBACK_PORTAL_RECEIPT,
         " C06 local: un error VOD tardío ya no consume la fuente alterna "
         "y Portal no entrega sobres HTTP 200 estructuralmente inválidos. "
         "Temporadas conserva orden, textos y selección. Sin contacto real "
         "con Portal ni cualificación nativa."),
        (RESPONSIBILITY_SPLIT_RECEIPT,
         " C06 local: política Portal separada del transporte, identidad de audio "
         "reutilizada en VideoPlayer y datos de ficha VOD sin estado SceneGraph. "
         "Ajustes reutiliza el componente de identidad. Sin aceptación física."),
        (ATTEMPTS_AND_MEDIA_PATH_RECEIPT,
         " C06 local: DirectPlay identifica formato por ruta y no por host. "
         "Preserva referencias relativas y el fallback opaco. Se caracteriza "
         "el presupuesto de Portal, la navegación auxiliar y el diseño "
         "de insignias. Sin aceptación física."),
        (VOD_CAPABILITY_PRESENTATION_RECEIPT,
         " C06 local: el fallback VOD omite sólo variantes ya descartadas "
         "por capacidad. Portal conserva orden y duplicados al preparar "
         "candidatos. Ajustes y la geometría de categorías no dependen "
         "del flujo de reproducción. Sin aceptación física."),
        (SEARCH_OVERLAY_RECEIPT,
         " C06 local: Búsqueda conserva resultados válidos y control parental; Vivo valida la caché; "
         "los temporizadores retirados no ocultan el OSD vigente. El intento "
         "Portal conserva la política de espera y cancelación. Sin aceptación física."),
        (MODULAR_PLAYBACK_RECEIPT,
         " C06 local: límites de VOD corto, aislamiento del estado de fuentes "
         "y distinción entre el contenedor MPEG-2 TS y el códec de video. "
         "Fixtures AVC/AAC de cuatro transportes en loopback; sin aprobación nativa."),
        (SELECTION_BOUNDARIES_RECEIPT,
         " C06 local: se distinguen los estados de recuperación y la evidencia "
         "multimedia. La guía Vivo aísla la medición y conserva el foco. "
         "La pérdida y restauración de init fMP4 se contrasta sólo en loopback."),
        (INTEGRAL_BACKLOG_RECEIPT,
         " C06 local: ManifestProxy retiene rangos y preserva offsets demostrables; "
         "se separa la política de audio TS y se persiste un orden reconstruido "
         "en caché. No acredita transporte nativo ni vigencia del CDN."),
        (REFERENCE_CUSTODY_RECEIPT,
         " C06 local: elaboración de ventana HLS independiente de IO y diagnóstico "
         "de Ajustes protegido del evento de apertura tardío. Cinco fuentes de "
         "referencia en custodia reproducible, no incorporadas al producto."),
        (PUBLICATION_CONTINUITY_RECEIPT,
         " C06 local: política de preferencia VOD y textos de conectividad "
         "separados con equivalencia observada; sin acceso al proveedor "
         "ni cualificación del dispositivo."),
        (PARALLEL_C06_RECEIPT,
         " C06 local: retiro del proxy Live al abrir VOD, cancelación TS "
         "revalidada, contexto VOD y ventana de catálogo separados. Se preserva "
         "la activación y no se acredita reproducción física."),
        (BOUNDED_COMPLETION_RECEIPT,
         " C06 local: VOD ignora el error anterior a instalar contenido; TS agota "
         "el búfer tras EOF; caché inválida conserva la semilla y la cuadrícula "
         "mantiene su navegación. La cualificación física permanece pendiente."),
        (CURRENT_SCOPE_RECEIPT,
         " C06 local: propiedad de avisos VOD y Favoritos, cliente TS desconectado, "
         "validación UTF-8 de subtítulos, etiquetas de catálogo y navegación de Ajustes. "
         "El contraste fMP4 distingue HTTP 200 de continuidad de cuadros, sin Roku físico."),
        (NEXT_BOUNDARIES_RECEIPT,
         " C06 local: secuencias HLS con URI sin extensión, páginas VOD con filas válidas "
         "y separación SRT con espacios. El encabezado de diagnóstico conserva su salida "
         "y no requiere perfiles. Sin cualificación Roku."),
        (OWN_SPRINT_ROKU_RECEIPT,
         " C06 local: renovación en MainScene sin OTA, recuento VOD ante totales inválidos "
         "y descarte de entradas malformadas de episodios. El gate Roku-only sigue "
         "bloqueado en Ajustes; no se declara activación ni reproducción física."),
        (OWNED_INDEPENDENCE_RECEIPT,
         " C06 local: Ajustes sin Puente, perfil propio con fábrica inerte y preparación "
         "compilable sin Desktop. C# separado y byte idéntico. No acredita reproducción "
         "física ni construcción o autorización de los tres distribuibles."),
        (VALUE_SPRINT_RECEIPT,
         " C06 local: avance VOD en el extremo de duración y fin de ventana HLS "
         "controlados. El perfil propio compila y sus insumos incluyen NOTICE; "
         "no se acreditan hardware, transporte del proveedor ni distribuibles."),
        (GRID_CODEC_TIMER_RECEIPT,
         " C06 local: sólo el temporizador vigente inicia el sondeo de códec del "
         "catálogo; se descartan eventos tardíos y duplicados. No es prueba física."),
        (DETAIL_CODEC_OWNER_RECEIPT,
         " C06 local: sólo el sondeo activo del detalle VOD puede actualizar "
         "la caché de códecs. Sin cualificación física."),
        (GRID_PROBE_DONE_RECEIPT,
         " C06 local: el catálogo sólo consume una finalización del sondeo "
         "vigente; no se acredita Roku físico."),
        (GRID_PROBE_RESULT_RECEIPT,
         " C06 local: se descartan datos de códec de lotes retirados, "
         "preservando resultados válidos que llegan después del aviso de fin."),
        (ACTIVE_PROXY_HANDOFF_RECEIPT,
         " C06 local: el fallback Live directo retira el proxy fallido antes "
         "de reproducir y descarta sus avisos tardíos. Sin cualificación física."),
        (DISPLAY_MODE_OWNER_RECEIPT,
         " C06 local: los avisos retirados de modo integrado no ocultan el "
         "menú ni reducen la pantalla completa vigente."),
        (LIVE_STATUS_NOTICE_RECEIPT,
         " C06 local: un aviso Live ya reemplazado no reaparece cuando el "
         "reproductor lo limpió; la revisión no se cualificó en hardware."),
        (SUBTITLE_DELAY_START_RECEIPT,
         " C06 local: los subtítulos que empiezan en cero no se muestran "
         "antes del retraso configurado. Sin cualificación física."),
    )
    for locator, note in updates:
        if (root / locator).is_file():
            apply_continuity_outcome(root, sheets, summary, locator, note)


def apply_continuity_outcome(root, sheets, summary, locator, note):
    """Conserva la procedencia por corte en ambas vistas locales."""
    receipt = audit.read(root, locator)
    rtm = next(row for row in sheets["Operational RTM"]["rows"] if row[0] == KEY)
    rtm[10] += " | " + locator
    rtm[12] += note
    task = next(row for row in sheets["Task Board"]["rows"] if row[0] == TASK)
    task[19] += note
    task[20] += " | " + locator
    for scope in receipt["scopes"]:
        sheets["References"]["rows"].append(["roku_local_continuity_tdd", scope["scope"], locator])
        sheets["Traceability Matrix"]["rows"].append(
            [scope["green"]["path"], "EXERCISES_SCOPE", KEY, "continuity_tdd_local", locator])
    if locator.endswith("/coord-current-scope/receipt.json"):
        local_transport = str(Path(locator).parent / "fmp4-loopback.json")
        sheets["Traceability Matrix"]["rows"].append(
            [local_transport, "EXERCISES_SCOPE", KEY, "http_loopback_not_native", locator])
    if "codec_abort" in receipt:
        sheets["Traceability Matrix"]["rows"].append(
            [receipt["codec_abort"]["green"]["path"], "EXERCISES_SCOPE", KEY,
             "codec_cache_emulator_local", locator])
        summary["roku_codec_cache_recovery_local"] = 4
    summary["roku_local_continuity_tdd"] = summary.get("roku_local_continuity_tdd", 0) + len(receipt["scopes"])
    for scope in receipt.get("characterizations", ()):
        sheets["References"]["rows"].append(["roku_semantic_characterization", scope["scope"], locator])
        sheets["Traceability Matrix"]["rows"].append(
            [scope["after"]["path"], "EXERCISES_SCOPE", KEY, "characterization_local", locator])

"""Verifica el expediente Windows existente sin ejecutar el kit."""

from collections import Counter
from io import BytesIO
from project_management_source_paths import CURRENT_APP, HISTORICAL_APP

import json
from pathlib import PurePosixPath
import re
from zipfile import ZipFile

import project_management_reconciliation as audit
from project_management_portable_adjudication import successes

RUN = ".agents/workspace/agent-engineering/runs/coord-native-qualification/"
RUNNER = "tests/desktop/run_native_characterization_recovery.ps1"
SOURCE = "XuperTV Roku vmanguangua fixed/installer/"
BASE = "305b00163b8f0f2301ce5935fa70f4d477ea2a3c"
NET48_LAUNCHER = "tests/desktop/compile_net48_characterization.sh"
ARCHIVE_SHA = "1b078dc69270d5820c783ccc995e370acd92e1c3e4b2b703dd030988db16349f"
KIT_SHA = "80f98f489d4d5f544c3f0f00db89d6b46dbb03a7dbddb464bad7fa6630cf54c2"
RUNNER_SHA = "64c80327da9856b0dec326b6b75517793d5c216da209aedd5ddec63701ef3f99"


def require(ok, message):
    """No reduce un expediente incompleto a un resultado positivo."""
    if not ok:
        raise ValueError(message)


def validate_exit(execution, verification, result):
    """Comprueba la evidencia de proceso, captura y terminación independientes."""
    require(int(execution.strip()) == 0 and result["execution_exit"] == result["verification_exit"] == 0
            and not result["timed_out"] and result["termination_error"] is None
            and result["capture_method"] == "System.Diagnostics.Process", "Native exit evidence")
    for name in ("execution_capture", "validator_capture"):
        observed = result[name]
        require(observed["exit_code"] == 0 and observed["exited"] is True
                and observed["capture_complete"] is True and observed["timed_out"] is False
                and observed["capture_error"] is None and observed["termination_error"] is None,
                f"Native capture evidence: {name}")
    require(not verification, "Native validator stderr is not empty")


def verify_case_lines(stdout, validation, names):
    """Admite sólo la población exacta, en orden y sin duplicados."""
    lines = stdout.decode().splitlines()
    observed = [(m[1], m[2]) for line in lines if (m := re.fullmatch(r"(PASS|FAIL|NOT_RUN) (.+)", line))]
    require(len(names) == len(set(names)) == 120 and [x[1] for x in observed] == names,
            "Native result catalog order or population")
    require(all(x[0] == "PASS" for x in observed), "Native campaign is not all PASS")
    validator = validation.decode().splitlines()
    require(validator == [f"PASS {name}" for name in names] +
            ["EXPECTED=120 OBSERVED=120 FAIL=0 NOT_RUN=0 MISSING=0"], "Native case validation report")
    return observed


def historical_compiler_input(name, actual):
    """Normaliza sólo las dos rutas de las mismas declaraciones C#."""
    if name not in (NET48_LAUNCHER, "tests/desktop/DesktopCharacterization.csproj"):
        return actual
    if name == "tests/desktop/DesktopCharacterization.csproj":
        for component, filename in (("bridge", "XuperTvBridge.cs"),
                                    ("installer", "XuperTvInstaller.cs")):
            historical = f'Include="../../{HISTORICAL_APP}/installer/{filename}"'.encode()
            for product_root in ("xupertv-desktop", "desktop"):
                current = f'Include="../../{product_root}/{component}/{filename}"'.encode()
                actual = actual.replace(current, historical)
    return actual.replace((CURRENT_APP + "/").encode(), (HISTORICAL_APP + "/").encode())


def verify_campaign(root):
    """Confronta ejecutable, runner, catálogo, fixtures, bitácoras y revisión."""
    report = audit.read(root, RUN + "xpr-native-0007-final-verification.json")
    archive_raw = (root / (RUN + "native-0007-recovery.zip")).read_bytes()
    require(audit.digest(archive_raw) == report["archive"]["sha256"] == ARCHIVE_SHA
            and len(archive_raw) == report["archive"]["bytes"] and report["revision"] == BASE
            and not report["scope"]["aggregate_product_acceptance"]
            and not report["scope"]["physical_roku"] and not report["scope"]["ota_real"],
            "Native archive identity or scope")
    runner = (root / RUNNER).read_bytes()
    require(audit.digest(runner) == report["kit"]["runner_recovery_sha256"] == RUNNER_SHA,
            "Recovery runner identity")
    kit_raw = (root / (RUN + "xpr-windows-native-kit-0007.zip")).read_bytes()
    require(audit.digest(kit_raw) == report["kit"]["sha256"] == KIT_SHA, "Original kit identity")
    with ZipFile(BytesIO(kit_raw)) as kit:
        metadata = json.loads(kit.read("native-kit.json"))
        require(len(kit.namelist()) == len(set(kit.namelist())) == 41
                and kit.testzip() is None and metadata["revision"] == BASE
                and metadata["case_count"] == 120 and len(metadata["fixtures"]) == 35, "Original kit contents")
        for path, key in (("expected-cases.txt", "catalog_sha256"),
                          ("DesktopCharacterization.exe", "executable_sha256"),
                          ("run_native_characterization.ps1", "runner_sha256")):
            require(audit.digest(kit.read(path)) == metadata[key], f"Kit entry {path}")
        for name, sha in metadata["fixtures"].items():
            require(PurePosixPath(name).name == name and audit.digest(kit.read("fixtures/" + name)) == sha,
                    f"Native fixture identity: {name}")
        audit.git(root, "merge-base", "--is-ancestor", BASE, "HEAD")
        for name, sha in metadata["binding_verification"]["compiler_inputs_identical"].items():
            original = audit.git(root, "show", f"{BASE}:{name}")
            require(audit.digest(original) == sha, f"Historical compiler input changed: {name}")
        names = kit.read("expected-cases.txt").decode().splitlines()
    with ZipFile(BytesIO(archive_raw)) as campaign:
        expected = {"case-results.log", "case-validation-errors.log", "environment.json", "exit-code.txt",
                    "run-result.json", "stderr.log", "stdout.log"}
        require(len(campaign.namelist()) == len(expected) == 7
                and set(campaign.namelist()) == expected == set(report["files"]) and campaign.testzip() is None,
                "Native archive file set")
        raw = {name: campaign.read(name) for name in expected}
        for name, data in raw.items():
            require(len(data) == report["files"][name]["bytes"]
                    and audit.digest(data) == report["files"][name]["sha256"], f"Native log {name}")
    env, result = json.loads(raw["environment.json"]), json.loads(raw["run-result.json"])
    require(env == report["environment"] and result == report["run_result"]
            and env["revision"] == BASE and env["file_system"] == "NTFS" and env["net48_release"] == 533509
            and env["expected_cases"] == 120 and env["recovery_runner_sha256"] == RUNNER_SHA
            and env["executable_sha256"] == metadata["executable_sha256"] == report["kit"]["executable_sha256"]
            and env["catalog_sha256"] == metadata["catalog_sha256"] == report["kit"]["catalog_sha256"]
            and env["original_runner_sha256"] == metadata["runner_sha256"] == report["kit"]["runner_original_sha256"]
            and not raw["stderr.log"], "Native run environment")
    validate_exit(raw["exit-code.txt"], raw["case-validation-errors.log"], result)
    rows = verify_case_lines(raw["stdout.log"], raw["case-results.log"], names)
    require([{"name": name, "result": verdict} for verdict, name in rows] == report["case_results"]["cases"],
            "Coordinación case receipt")
    require(dict(Counter(name.split()[0] for _, name in rows)) ==
            {"Bridge": 35, "Installer": 76, "Harness": 9}, "Native component populations")
    source = (root / (RUN + "native-stdout.log")).read_bytes()
    require(source == raw["stdout.log"], "Individual native evidence locator")
    return report, rows


PARTIAL_RECEIPT = "doc/project-management/planning/quality/windows-desktop-partial.json"
PARTIAL_AUTHORITY = "94c38f3e732e2fb5ce427b3fc5f7e7ef2a1e3bcb"
PARTIAL_REVISION = "d75669961f3fecc70651d15ce5680bfbdeebde7f"
PARTIAL_ARCHIVE_SHA = "959384f88bd7ff6616450bf41cbaec9136b8be75ae00e0e4fb17f5f7470be7db"


def apply_windows_desktop_partial(root, sheets, summary):
    """Proyecta un recibo histórico parcial sin alterar totales nativos."""
    path = root / PARTIAL_RECEIPT
    if not path.is_file():
        return
    raw = path.read_bytes()
    require(raw == audit.git(root, "show", f"{PARTIAL_AUTHORITY}:{PARTIAL_RECEIPT}"),
            "Partial Windows receipt differs from its committed bytes")
    receipt = json.loads(raw)
    require(receipt["record"] == "XPR-WIN-D756-PARTIAL"
            and receipt["revision"] == PARTIAL_REVISION
            and receipt["archive"]["sha256"] == PARTIAL_ARCHIVE_SHA
            and receipt["disposition"] == "PARTIAL_NATIVE_EVIDENCE_EXIT_CAPTURE_PENDING"
            and receipt["native_reexecuted"] is False
            and receipt["product_acceptance"] is False, "Partial Windows receipt scope")
    checks = receipt["checks"]
    expected = {"restore": ("PASS", 0), "resolve_references": ("PASS", 0),
                "listener_compile": ("PASS", 0), "listener": ("INCOMPLETE", None),
                "sessions": ("NOT_RUN", None), "roku_media": ("NOT_RUN", None)}
    require({name: (check["state"], check["exit_code"]) for name, check in checks.items()}
            == expected and checks["listener"]["pass_labels"] == 9
            and checks["resolve_references"]["distinct_references"] == 12,
            "Partial Windows receipt results")
    summary["windows_desktop_partial"] = {
        "record": receipt["record"], "revision": PARTIAL_REVISION,
        "scope": "historical_partial", "restore": "PASS", "resolve_references": "PASS",
        "distinct_references": 12, "listener_compile": "PASS", "listener_state": "INCOMPLETE",
        "listener_pass_labels_observed": 9, "listener_exit": None, "sessions": "NOT_RUN",
        "roku_media": "NOT_RUN", "native_reexecuted": False, "product_acceptance": False,
    }
    sheets["Traceability Matrix"]["rows"].append([
        PARTIAL_RECEIPT, "EVIDENCES", "XPR-COORD-OBL-NATIVE",
        "Restore, referencias y compilación comprobados; listener sin código de salida.",
        PARTIAL_RECEIPT,
    ])


RESUME_RECEIPT = "doc/project-management/planning/quality/windows-desktop-resume.json"
RESUME_AUTHORITY = "8c813b76f25f1d81ba6b6fa7b0bb82c4f372502c"
RESUME_ARCHIVE_SHA = "d2147cadde9684e34c32a511aa273954bd5f82355250a6ef45133c528e5c9fab"


def apply_windows_desktop_resume(root, sheets, summary):
    """Proyecta el complemento 9+19 sin sumar otras campañas."""
    path = root / RESUME_RECEIPT
    if not path.is_file():
        return
    raw = path.read_bytes()
    require(raw == audit.git(root, "show", f"{RESUME_AUTHORITY}:{RESUME_RECEIPT}"),
            "Windows resume receipt differs from its committed bytes")
    receipt = json.loads(raw)
    require(receipt["record"] == "XPR-WIN-D756-NATIVE-RESUME"
            and receipt["revision"] == PARTIAL_REVISION
            and receipt["previous_receipt"] == PARTIAL_RECEIPT
            and receipt["archive"]["sha256"] == RESUME_ARCHIVE_SHA
            and receipt["disposition"] == "VERIFIED_NATIVE_HARNESSES_SCOPED"
            and receipt["native_reexecuted"] is False
            and receipt["product_acceptance"] is False
            and receipt["successor"]["disposition"] == "REVALIDATION_REQUIRED",
            "Windows resume receipt scope")
    for name, count in (("listener", 9), ("session", 19)):
        check = receipt["checks"][name]
        require((check["state"], check["exit_code"], check["pass_labels"], check["stderr_bytes"])
                == ("PASS", 0, count, 0), f"Windows resume {name} results")
    summary["windows_desktop_resume"] = {
        "record": receipt["record"], "revision": PARTIAL_REVISION,
        "scope": "historical_harnesses_only", "listener_pass": 9, "session_pass": 19,
        "native_harness_pass": 28, "additional_current_cases": 0,
        "native_reexecuted": False, "product_acceptance": False,
        "successor": "REVALIDATION_REQUIRED",
    }
    sheets["Traceability Matrix"]["rows"].append([
        RESUME_RECEIPT, "EVIDENCES", "XPR-COORD-OBL-NATIVE",
        "9 TCP y 19 de sesión en corte histórico; sin cualificación del sucesor.",
        RESUME_RECEIPT,
    ])


AUTOMATED_RECEIPT = "doc/project-management/planning/quality/windows-desktop-automated.json"
AUTOMATED_AUTHORITY = "3a5be474f4fe57a90f212dcf0a076de3a39c7ce4"
AUTOMATED_REVISION = "8f524480ee02f902e3261b9278ccd577d75cbdc7"
AUTOMATED_ARCHIVE_SHA = "9af39c9c79c3a6af488245095d1e5e7df331001cbd18637f2e2dbb111d974a6f"


def apply_windows_desktop_automated(root, sheets, summary):
    """Registra la cohorte de 40 sin promover el producto ni sumar 28 previos."""
    path = root / AUTOMATED_RECEIPT
    if not path.is_file():
        return
    raw = path.read_bytes()
    require(raw == audit.git(root, "show", f"{AUTOMATED_AUTHORITY}:{AUTOMATED_RECEIPT}"),
            "Automated Windows receipt differs from its committed bytes")
    receipt = json.loads(raw)
    require(receipt["record"] == "XPR-WIN-8F524480-AUTOMATED"
            and receipt["revision"] == AUTOMATED_REVISION
            and receipt["archive"]["sha256"] == AUTOMATED_ARCHIVE_SHA
            and receipt["disposition"] == "VERIFIED_NATIVE_HARNESSES_SCOPED"
            and receipt["native_reexecuted"] is False
            and receipt["product_acceptance"] is False
            and receipt["physical"] == receipt["product_build"] == "NOT_RUN"
            and receipt["acceptance"]["native_harness_cases"] == 40
            and receipt["acceptance"]["prior_historical_cases_counted_again"] == 0,
            "Automated Windows receipt scope")
    checks = receipt["checks"]
    for name in ("sdk-version", "restore", "resolve_references", "listener-compile",
                 "session-compile", "listener", "session"):
        require((checks[name]["state"], checks[name]["exit_code"], checks[name]["stderr_bytes"])
                == ("PASS", 0, 0), f"Automated Windows {name} result")
    require((checks["executor"]["state"], checks["executor"]["exit_code"]) == ("PASS", None),
            "Automated Windows executor receipt scope")
    require(checks["resolve_references"]["distinct_references"] == 12,
            "Automated Windows reference population")
    for name, count in (("listener", 9), ("session", 31)):
        check = checks[name]
        require((check["state"], check["exit_code"], check["pass_labels"], check["stderr_bytes"])
                == ("PASS", 0, count, 0), f"Automated Windows {name} results")
    summary["windows_desktop_automated"] = {
        "record": receipt["record"], "revision": AUTOMATED_REVISION,
        "scope": "windows_native_harnesses_only", "native_harness_pass": 40,
        "listener_pass": 9, "session_pass": 31, "distinct_references": 12,
        "prior_historical_cases_counted_again": 0, "product_acceptance": False,
        "native_reexecuted": False, "roku_physical": "NOT_RUN", "product_build": "NOT_RUN",
    }
    sheets["Traceability Matrix"]["rows"].append([
        AUTOMATED_RECEIPT, "EVIDENCES", "XPR-COORD-OBL-NATIVE",
        "9 TCP y 31 de sesión; sin cualificación del producto ni crédito histórico repetido.",
        AUTOMATED_RECEIPT,
    ])


ROKU_MEDIA_RECEIPT = "doc/project-management/planning/quality/windows-roku-media.json"
ROKU_MEDIA_AUTHORITY = "0cd2e8d9ec1753eceaadd9eb50be3c298a1231f3"
ROKU_MEDIA_REVISION = "7b58ca63303d3269d218d1db26f7876a247f827b"
ROKU_MEDIA_ARCHIVE = "2610ee5f50cadd6e9fb56f69b6193dd1921606e3f471435892de3e8be8794061"


def apply_windows_roku_media(root, sheets, summary):
    """Proyecta sólo la cohorte sintética del corte verificado."""
    raw = (root / ROKU_MEDIA_RECEIPT).read_bytes()
    require(raw == audit.git(root, "show", f"{ROKU_MEDIA_AUTHORITY}:{ROKU_MEDIA_RECEIPT}"),
            "Windows Roku media receipt differs from its committed bytes")
    receipt = json.loads(raw)
    audit.git(root, "merge-base", "--is-ancestor", ROKU_MEDIA_REVISION, "HEAD")
    require(receipt["revision"] == ROKU_MEDIA_REVISION
            and receipt["platform"] == "windows-x64"
            and receipt["disposition"] == "VERIFIED_WINDOWS_SYNTHETIC_MEDIA_SCOPED"
            and receipt["archive"]["sha256"] == ROKU_MEDIA_ARCHIVE
            and receipt["archive"]["entries_verified"] == 24
            and receipt["compile"]["entries"] == 122
            and receipt["successor"] == "REVALIDATION_REQUIRED"
            and receipt["product_acceptance"] is receipt["native_reexecuted"] is False
            and all(receipt[k] == "NOT_RUN" for k in
                    ("physical", "native_video_node", "product_build", "deployment")),
            "Windows Roku media receipt scope")
    checks = receipt["checks"]
    require(set(checks) == {"node-version", "brs-version", "media-integrity", "ffmpeg-version",
                           "ffprobe-version", "roku-source", "media-loopback"}
            and all((v["exit_code"], v["stderr_bytes"]) == (0, 0) for v in checks.values()),
            "Windows Roku media command evidence")
    media = receipt["synthetic"]
    require({row["transport"] for row in media["formats"]} ==
            {"progressive_mp4", "hls_mpegts", "hls_fmp4", "progressive_mpegts"}
            and len(media["formats"]) == 4
            and all(row["decode"] == "PASS" for row in media["formats"])
            and media["requests"] == 55 and media["http_status_counts"] == {"200": 48, "404": 7}
            and media["clean_checkout"] is True and len(media["controls"]) == 4,
            "Windows Roku media loopback evidence")
    summary["windows_roku_synthetic_media"] = {
        "record": receipt["record"], "revision": ROKU_MEDIA_REVISION,
        "scope": "windows_x64_source_and_synthetic_media_only", "formats_pass": 4,
        "compile_entries": 122, "http_requests": 55, "negative_controls": len(media["controls"]),
        "roku_physical": "NOT_RUN", "product_acceptance": False, "native_reexecuted": False,
        "successor": "REVALIDATION_REQUIRED",
    }
    sheets["Traceability Matrix"]["rows"].append([
        ROKU_MEDIA_RECEIPT, "EVIDENCES", "XPR-COORD-OBL-NATIVE",
        "Compilación de fuentes y medios sintéticos Windows; sin aceptación física ni del sucesor.",
        ROKU_MEDIA_RECEIPT,
    ])


ROKU_REPLAY_REPORT = "doc/project-management/planning/quality/windows-roku-replay-reported.json"
ROKU_REPLAY_REPORT_AUTHORITY = "2fb20ed0b5980e07e6cc37863d77f55b217fefb9"


def apply_windows_roku_replay_report(root, sheets, summary):
    """Proyecta lo reportado por Dirección sin adjudicar casos."""
    raw = (root / ROKU_REPLAY_REPORT).read_bytes()
    require(raw == audit.git(root, "show", f"{ROKU_REPLAY_REPORT_AUTHORITY}:{ROKU_REPLAY_REPORT}"),
            "Windows Roku replay report differs from its committed bytes")
    report = json.loads(raw)
    counts = report["suites_no_assertions_reported"]
    missing = sum(counts.values())
    require(report["revision"] == ROKU_MEDIA_REVISION
            and report["source"] == "DIRECTION_REPORT"
            and report["state"] == "INCOMPLETE_PENDING_ORIGINAL_LOGS"
            and report["root_cause"] == "NOT_CONFIRMED"
            and report["physical"] == "NOT_RUN"
            and report["adjudicated_assertions_added"] == report["confirmed_functional_failures"] == 0
            and report["suites_completed_reported"] + len(counts) == report["suites_expected"] == 11
            and report["pass_assertions_reported"] + missing == report["total_assertions_expected"] == 362,
            "Windows Roku replay report scope")
    summary["windows_roku_replay_reported"] = {
        "record": report["record"], "revision": report["revision"], "state": report["state"],
        "pass_reported": report["pass_assertions_reported"], "assertions_not_emitted": missing,
        "functional_failures_confirmed": 0, "assertions_added": 0,
        "root_cause": "NOT_CONFIRMED", "physical": "NOT_RUN",
    }
    sheets["Traceability Matrix"]["rows"].append([
        ROKU_REPLAY_REPORT, "EVIDENCES", "XPR-COORD-OBL-NATIVE",
        "Informe parcial de Dirección, sin adjudicación ni modificación de los casos.",
        ROKU_REPLAY_REPORT,
    ])


SCENEGRAPH_DISCOVERY_REPORT = "doc/project-management/planning/quality/windows-scenegraph-discovery-reported.json"
SCENEGRAPH_DISCOVERY_AUTHORITY = "c4fd8999b72ff0c91f8579a2541dbd2415fc74da"


def apply_windows_scenegraph_discovery_report(root, sheets, summary):
    """Registra el diagnóstico sin agregar casos ejecutados."""
    raw = (root / SCENEGRAPH_DISCOVERY_REPORT).read_bytes()
    require(raw == audit.git(root, "show", f"{SCENEGRAPH_DISCOVERY_AUTHORITY}:{SCENEGRAPH_DISCOVERY_REPORT}"),
            "Windows SceneGraph report differs from its committed bytes")
    report = json.loads(raw)
    previous = summary["windows_roku_replay_reported"]
    require(report["previous_record"] == previous["record"]
            and report["revision"] == previous["revision"] == ROKU_MEDIA_REVISION
            and report["source"] == "DIRECTION_INDEPENDENT_WINDOWS_REPRODUCTION"
            and report["isolated_builtin_group"] == "PASS"
            and report["isolated_custom_discovery"] == "FAIL"
            and report["isolated_process_exit"] == 0
            and report["historical_pass"] == previous["pass_reported"] == 182
            and report["historical_not_run"] == previous["assertions_not_emitted"] == 180
            and report["diagnostic_assertions_added_to_campaign"] == report["historical_functional_failures_confirmed"] == 0
            and report["failure_boundary"] == "CUSTOM_COMPONENT_DISCOVERY"
            and report["exact_internal_cause"] == "NOT_CONFIRMED"
            and report["xpr_product_executed_in_probe"] is False
            and report["roku_physical"] == "NOT_RUN",
            "Windows SceneGraph diagnostic scope")
    summary["windows_scenegraph_discovery"] = {
        "record": report["record"], "revision": report["revision"],
        "historical_pass": report["historical_pass"], "historical_not_run": report["historical_not_run"],
        "builtin_group": report["isolated_builtin_group"],
        "custom_discovery": report["isolated_custom_discovery"],
        "child_exit": report["isolated_process_exit"],
        "exact_internal_cause": "NOT_CONFIRMED", "physical": "NOT_RUN",
    }
    sheets["Traceability Matrix"]["rows"].append([
        SCENEGRAPH_DISCOVERY_REPORT, "EVIDENCES", "XPR-COORD-OBL-NATIVE",
        "Diagnóstico aislado de descubrimiento; 180 NOT_RUN, sin crédito funcional.",
        SCENEGRAPH_DISCOVERY_REPORT,
    ])


SCENEGRAPH_PATTERN_REPORT = "doc/project-management/planning/quality/windows-scenegraph-pattern-confirmed.json"
SCENEGRAPH_PATTERN_AUTHORITY = "7c9051eff409e6afe4e1d99c94d6131fd8be1253"


def apply_windows_scenegraph_pattern_report(root, sheets, summary):
    """Distingue confirmar el patrón de ejecutar el arnés corregido."""
    raw = (root / SCENEGRAPH_PATTERN_REPORT).read_bytes()
    require(raw == audit.git(root, "show", f"{SCENEGRAPH_PATTERN_AUTHORITY}:{SCENEGRAPH_PATTERN_REPORT}"),
            "Windows SceneGraph pattern report differs from its committed bytes")
    report = json.loads(raw)
    prior = summary["windows_scenegraph_discovery"]
    require(report["previous_record"] == prior["record"]
            and report["revision"] == prior["revision"] == ROKU_MEDIA_REVISION
            and report["source"] == "DIRECTION_TARGETED_WINDOWS_REPRODUCTION"
            and report["same_synthetic_xml"] is True
            and report["brs"] == "0.45.0"
            and report["windows_absolute_join_matches"] == []
            and report["slash_absolute_found"] == "XprDiscoveryProbe.xml"
            and report["relative_cwd_found"] == "components/XprDiscoveryProbe.xml"
            and report["builtin_group"] == "PASS" and report["unadapted_custom_component"] == "FAIL"
            and report["cause"] == "WIN32_ABSOLUTE_GLOB_SEPARATOR_INCOMPATIBILITY"
            and report["historical_pass"] == prior["historical_pass"] == 182
            and report["historical_not_run"] == prior["historical_not_run"] == 180
            and report["historical_functional_failures_confirmed"] == 0
            and report["compatibility_reexecution"] == report["roku_physical"] == "NOT_RUN",
            "Windows SceneGraph pattern reproduction scope")
    summary["windows_scenegraph_pattern_confirmed"] = {
        "record": report["record"], "revision": report["revision"], "cause": report["cause"],
        "historical_pass": 182, "historical_not_run": 180,
        "compatibility_reexecution": "NOT_RUN", "physical": "NOT_RUN",
    }
    sheets["Traceability Matrix"]["rows"].append([
        SCENEGRAPH_PATTERN_REPORT, "EVIDENCES", "XPR-COORD-OBL-NATIVE",
        "Incompatibilidad de patrón confirmada; ejecución corregida pendiente.",
        SCENEGRAPH_PATTERN_REPORT,
    ])


ROKU_REPLAY_COMPLEMENT = "doc/project-management/planning/quality/windows-roku-replay-complementary.json"
ROKU_REPLAY_COMPLEMENT_AUTHORITY = "26ebae1aef030f477b48ed10f992012ab0487482"
ROKU_REPLAY_COMPLEMENT_SHA = "3d623936188808d58fa1c01c06e377f3132dc23c4c3c251642fc85a718d480b7"


def apply_windows_roku_replay_complement(root, sheets, summary):
    """Muestra sólo la cobertura histórica acumulada en dos ejecuciones."""
    raw = (root / ROKU_REPLAY_COMPLEMENT).read_bytes()
    require(raw == audit.git(root, "show", f"{ROKU_REPLAY_COMPLEMENT_AUTHORITY}:{ROKU_REPLAY_COMPLEMENT}"),
            "Windows replay complement differs from its committed bytes")
    receipt = json.loads(raw)
    initial = summary["windows_roku_replay_reported"]
    archive = receipt["archive"]
    original = receipt["original_run"]
    complement = receipt["complementary_run"]
    suites = complement["suites"]
    require(receipt["revision"] == initial["revision"] == ROKU_MEDIA_REVISION
            and receipt["previous_record"] == initial["record"]
            and (archive["sha256"], archive["bytes"], archive["entries_crc_verified"]) ==
                (ROKU_REPLAY_COMPLEMENT_SHA, 16409, 43)
            and original["pass"] == initial["pass_reported"] == 182
            and original["not_run"] == initial["assertions_not_emitted"] == 180
            and original["aggregate_status"] == "INCOMPLETE"
            and original["aggregate_exit_from_direction"] == 1
            and complement["pass"] == 180 and complement["original_cases_recounted"] == 0
            and receipt["accumulated_distinct_assertions"] == receipt["independent_linux_assertions_matched"] == 362
            and receipt["single_complete_run"] is receipt["experimental_dependency"]["versioned_adapter"] is False
            and receipt["versioned_adapter_windows_revalidation"] == receipt["physical_roku"] ==
                receipt["production_build"] == "NOT_RUN"
            and receipt["successor"] == "REVALIDATION_REQUIRED",
            "Windows replay complement scope")
    expected = {"playback_transitions": 31, "session_ownership": 46,
                "session_delivery": 64, "audio_ownership": 39}
    require(set(suites) == set(expected)
            and {key for key, value in original["suites"].items() if value["state"] == "NOT_RUN"} == set(expected)
            and all(suites[key]["assertions_passed"] == count
                    and suites[key]["child_exit_code"] == 0 and suites[key]["state"] == "PASS"
                    and suites[key]["matches_independent_linux_assertions"] is True
                    and original["suites"][key]["assertions_passed"] == 0
                    for key, count in expected.items()),
            "Windows replay complementary suites are not disjoint")
    summary["windows_roku_replay_complementary"] = {
        "record": receipt["record"], "revision": receipt["revision"],
        "original_pass": 182, "original_not_run": 180, "complementary_pass": 180,
        "accumulated_distinct": 362, "single_complete_run": False,
        "adapter_windows_revalidation": "NOT_RUN", "successor": "REVALIDATION_REQUIRED",
    }
    sheets["Traceability Matrix"]["rows"].append([
        ROKU_REPLAY_COMPLEMENT, "EVIDENCES", "XPR-COORD-OBL-NATIVE",
        "Dos ejecuciones históricas; sin aceptación de la punta ni del adaptador versionado.",
        ROKU_REPLAY_COMPLEMENT,
    ])


ROKU_REPLAY_VERSIONED = "doc/project-management/planning/quality/windows-roku-replay-versioned.json"
ROKU_REPLAY_VERSIONED_AUTHORITY = "f268f330849cdbecd887d39f4256996abfb6017e"
ROKU_REPLAY_VERSIONED_REVISION = "92eb592d09440cc8a266228fa9e6197ac5ebc1f8"
ROKU_REPLAY_VERSIONED_SHA = "94551727ab8d27ab1cbc685f46c4836ba9408dab56e06700e663ce8454f15113"


def apply_windows_roku_replay_versioned(root, sheets, summary):
    """Registra una única ejecución Windows y su límite de aceptación."""
    raw = (root / ROKU_REPLAY_VERSIONED).read_bytes()
    require(raw == audit.git(root, "show", f"{ROKU_REPLAY_VERSIONED_AUTHORITY}:{ROKU_REPLAY_VERSIONED}"),
            "Versioned Windows replay differs from its committed bytes")
    receipt = json.loads(raw)
    archive = receipt["archive"]
    expected = {"audio": 19, "manifest": 12, "manifest_window": 48, "playback_transitions": 31,
                "bridge_transport": 35, "session_ownership": 46, "session_delivery": 64,
                "audio_ownership": 39, "track_selection": 35, "codec_capabilities": 23,
                "audio_language_priority": 10}
    require(receipt["revision"] == ROKU_REPLAY_VERSIONED_REVISION
            and receipt["scope"] == "windows_x64_versioned_brightscript_harness_only"
            and receipt["authority"] == "DIRECTION_ACCEPTED_EXACT_REVISION"
            and (archive["sha256"], archive["bytes"], archive["entries_crc_verified"]) ==
                (ROKU_REPLAY_VERSIONED_SHA, 15304, 33)
            and receipt["single_run"] is receipt["interpreter_original_hash_preserved"] is True
            and receipt["archive_clean_checkout"] is True
            and receipt["environment"] == {"node": "22.16.0", "node_driver": "private",
                "brs": "0.45.0", "fast_glob": "3.3.3", "bsc": "0.73.9",
                "scenegraph_adapter": "on", "coverage": "off"}
            and receipt["adapter_preflight"] == "PASS_SCENEGRAPH_XML_DISCOVERY"
            and receipt["assertions_passed"] == receipt["ordered_assertions_match_independent_linux_same_cut"] == 362
            and receipt["suites_passed"] == len(expected)
            and receipt["aggregate_exit"] == receipt["bsc_exit"] == receipt["historical_cases_counted_again"] == 0
            and receipt["production_build"] == receipt["physical_roku"] == receipt["native_bridge"] == "NOT_RUN"
            and receipt["coverage_credit"] is False and receipt["successor"] == "REVALIDATION_REQUIRED",
            "Versioned Windows replay evidence scope")
    suites = receipt["suites"]
    require(set(suites) == set(expected)
            and all((suites[k]["state"], suites[k]["exit"], suites[k]["pass"]) == ("PASS", 0, n)
                    for k, n in expected.items()), "Versioned Windows replay suite ledger")
    for name, expected_sha in receipt["expected_git_tool_source_hashes"].items():
        require(audit.digest(audit.git(root, "show", f"{ROKU_REPLAY_VERSIONED_REVISION}:{name}")) == expected_sha,
                "Versioned Windows replay tool source mismatch")
    summary["windows_roku_replay_versioned"] = {
        "record": receipt["record"], "revision": receipt["revision"], "assertions_passed": 362,
        "suites_passed": 11, "single_run": True, "scope": receipt["scope"],
        "physical_roku": "NOT_RUN", "native_bridge": "NOT_RUN", "successor": "REVALIDATION_REQUIRED",
    }
    sheets["Traceability Matrix"]["rows"].append([
        ROKU_REPLAY_VERSIONED, "EVIDENCES", "XPR-COORD-OBL-NATIVE",
        "362 aserciones en una campaña Windows del arnés; sin cobertura ni producto.",
        ROKU_REPLAY_VERSIONED,
    ])


def apply(root, sheets, summary):
    """Registra la campaña única y sus límites, sin cambiar las 113 filas históricas."""
    apply_windows_desktop_partial(root, sheets, summary)
    apply_windows_desktop_resume(root, sheets, summary)
    apply_windows_desktop_automated(root, sheets, summary)
    apply_windows_roku_media(root, sheets, summary)
    apply_windows_roku_replay_report(root, sheets, summary)
    apply_windows_scenegraph_discovery_report(root, sheets, summary)
    apply_windows_scenegraph_pattern_report(root, sheets, summary)
    apply_windows_roku_replay_complement(root, sheets, summary)
    apply_windows_roku_replay_versioned(root, sheets, summary)
    report, results = verify_campaign(root)
    evidence = RUN + "native-stdout.log"
    receipt = RUN + "xpr-native-0007-final-verification.json"
    kit = sheets["Native Kit Catalog"]
    for index, heading in {0: "Catalog origin population", 7: "Catalog origin declared revision",
                           8: "Catalog origin kit SHA-256"}.items():
        kit["headers"][index] = heading
    kit["headers"].extend(["Observed campaign", "Observed evidence", "Observed revision", "Qualification scope",
                           "Observed kit SHA-256", "Observed executable SHA-256"])
    observed = {name: (index, result) for index, (result, name) in enumerate(results, 1)}
    scope = audit.read(root, RUN + "scope-review.json")["partition_by_oracle_non_additive"]
    partition = {index: group for group, rec in scope.items() for index in rec["stdout_lines"]}
    require(set(partition) == set(range(1, 121))
            and sum(len(row["stdout_lines"]) for row in scope.values()) == 120, "Native oracle scope partition")
    for row in kit["rows"]:
        if row[0] == "kit_0006_candidate":
            idx, result = observed[row[1]]
            row[5] = result
            row.extend([report["record"], f"{evidence}:{idx}", BASE, partition[idx],
                        KIT_SHA, report["kit"]["executable_sha256"]])
        else:
            row.extend([None] * 6)
    kit["note"] = "Una campaña Windows/NTFS; la comparación de 113 históricos no se suma ni se reescribe."
    summary["native_0007"] = {"pass": 120, "fail": 0, "not_run": 0, "files_verified": 7,
        "components": {"Bridge": 35, "Installer": 76, "Harness": 9}, "revision": BASE,
        "native_reexecuted": False, "product_acceptance": False,
        "active_launcher_native_verification": "NOT_RUN"}
    summary["audit_populations"]["kit_executed"] = 120
    old_pending = next(r for r in sheets["Audit Findings"]["rows"] if r[0] == "D05")
    old_pending[2:] = ["verified_ntfs_bounded_residuals_open",
        "Cuatro oráculos NTFS reales: reemplazo, bloqueo exclusivo, ausencia idempotente y reintento. "
        "Denegación ACL e interrupción abrupta no acreditadas; STA sigue separado.",
        receipt, "Planear sólo pruebas discriminantes de ACL y corte abrupto; no repetir los 120 casos."]
    for key, boundary in (
        ("XPR-COORD-OBL-D05", "Cuatro controles NTFS aceptados por alcance; ACL, corte abrupto y STA no se infieren."),
        ("XPR-COORD-OBL-D02-R02", "22 casos afines en banco de pruebas; no acredita socket/STOP/scheduler real."),
        ("XPR-COORD-OBL-NATIVE", "120 casos Windows/NTFS verificados; quedan Roku físico y arneses STA específicos."),
    ):
        content = (root / evidence).read_bytes()
        sheets["Evidence Register"]["rows"].append([key, "Windows/net48 NTFS 0007", evidence,
            audit.digest(content), len(content), "XPR-COORD-01", BASE, "available", "verified_windows_archive",
            "native_campaign_not_additive", receipt])
        sheets["Traceability Matrix"]["rows"].append([evidence, "EVIDENCES", key, "scoped_native_campaign", receipt])
        sheets["Compliance Matrix"]["rows"].append([key, "scoped_native_campaign", boundary, receipt])
    sheets["Deliverables"]["rows"].append([report["record"], "verified_native_not_product_accepted",
                                          BASE, receipt, "native_campaign"])
    sheets["Project Information"]["rows"].append(["Historical Windows/net48 campaign",
        "120 PASS del corte 0007; no reejecución, cualificación actual ni aceptación integral.", receipt])

    r05_path = RUN + "menu-confirmation.log"
    r05 = (root / r05_path).read_bytes()
    tests = successes(r05, allow_br_json=True)
    require(len(tests) == 10 and audit.digest(r05) ==
            "993f3c47a0b91465c5984d4034a157661e22eac716147a89a128472c6b7f7cf5",
            "R05 locally executed menu fixture")
    r05_revision = "54fc32bf75ae1010aac37e32da2525eb6a1be305"
    for line, obs in tests:
        sheets["Directed Results"]["rows"].append(["Roku / intención de pista", obs["label"], "scoped_green",
            "PASS", "brs local / inventario de prueba", "directed_non_additive", r05_revision,
            f"{r05_path}:{line}", audit.digest(r05), json.dumps(obs["expected"]), json.dumps(obs["actual"]),
            "R05 (criterio acotado de menú)", "doc/requirements/audio-selection.rst", "NOT_RUN", "excluded"])
    summary["audit_populations"]["directed_phase_records"] += len(tests)
    summary["native_0007"]["roku_r05_local_pass_separate"] = len(tests)

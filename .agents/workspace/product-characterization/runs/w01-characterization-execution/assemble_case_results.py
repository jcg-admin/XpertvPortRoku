"""Conciliar aserciones, revisiones y cobertura con los registros reales."""

import hashlib
import json
import re
import subprocess
from pathlib import Path

RUN = Path(__file__).resolve().parent
REPO = RUN.parents[4]
CHANNEL = "XuperTV Roku vmanguangua fixed"
SUITES = {
    "audio": ("TsAudioProxyTests", "Tasks/TsAudioProxy"),
    "manifest": ("ManifestProxyTests", "Tasks/ManifestProxy"),
    "manifest_window": ("manifest_window", "Tasks/ManifestProxy"),
    "playback_transitions": ("playback_transitions", "VideoPlayer"),
    "session_ownership": ("session_ownership", "VideoPlayer"),
    "bridge_transport": ("bridge_transport", "Tasks/BridgeTask"),
    "track_selection": ("track_selection", "Tasks/TsAudioProxy"),
    "audio_language_priority": ("audio_language_priority",
                                "Tasks/TsAudioProxy"),
    "audio_ownership": ("audio_ownership", "VideoPlayer"),
    "codec_capabilities": ("codec_capabilities", "Tasks/CodecProbeTask"),
}
RUNTIME = {
    "node": "24.24.0",
    "npm": "11.21.3",
    "brs": "0.45.0",
    "brighterscript": "0.73.9",
    "profile": "DIAGNOSTIC_NONCONTRACTUAL_NODE_NPM",
}


def source_bytes(revision, path):
    """Recuperar el archivo versionado por identidad."""
    return subprocess.check_output(
        ["git", "-C", str(REPO), "show", f"{revision}:{path}"]
    )


def identity(revision, path):
    """Registrar SHA-256 y revisión sin depender del árbol de trabajo."""
    return {
        "path": path,
        "revision": revision,
        "sha256": hashlib.sha256(source_bytes(revision, path)).hexdigest(),
    }


def locate(revision, path, label):
    """Ubicar la aserción literal o parametrizada en el código original."""
    lines = source_bytes(revision, path).decode().splitlines()
    candidates = [
        (index, line) for index, line in enumerate(lines, 1)
        if f'("{label}",' in line
    ]
    if not candidates:
        for action in ("session", "stop"):
            if label.startswith(action + " "):
                suffix = label[len(action):]
                candidates = [
                    (index, line)
                    for index, line in enumerate(lines, 1)
                    if f'action + "{suffix}"' in line
                ]
    assert len(candidates) == 1, (label, candidates)
    index, line = candidates[0]
    return {**identity(revision, path), "line": index, "statement": line}


def historical_expected(statement):
    """Evaluar sólo literales y la plantilla histórica conocida."""
    token = re.search(r'AssertEqual\("[^"]+", ([^,]+),', statement)[1]
    if token == "head":
        return "#EXTM3U\n#EXT-X-TARGETDURATION:4\n"
    return json.loads(token)


def cases(stage, revision):
    """Leer las aserciones sin equiparar exit=0 con éxito."""
    records = []
    for suite, (test, component) in SUITES.items():
        test_path = f"tests/roku/{test}.brs"
        xml_path = f"{CHANNEL}/components/{component}.xml"
        folder = RUN / "logs" / stage
        log = folder / f"{suite}.log"
        status_code = int(log.with_suffix(".exit").read_text())
        failures = 0
        for number, line in enumerate(log.read_text().splitlines(), 1):
            if not line.startswith(("PASS ", "FAIL ")):
                continue
            outcome, payload = line.split(" ", 1)
            failures += outcome == "FAIL"
            if payload.startswith("{"):
                record = json.loads(payload)
                observed_kind = "raw_printed_value"
            else:
                assertion = locate(revision, test_path, payload)
                expected = historical_expected(assertion["statement"])
                assert outcome == "PASS"
                record = {
                    "label": payload,
                    "expected": expected,
                    "actual": expected,
                }
                observed_kind = "equality_confirmed_not_raw_printed"
            assertion = locate(revision, test_path, record["label"])
            records.append({
                "suite": suite,
                "case": record["label"],
                "status": outcome,
                "expected": record["expected"],
                "observed": record["actual"],
                "observed_kind": observed_kind,
                "assertion": assertion,
                "component_xml": identity(revision, xml_path),
                "log": str(log.relative_to(RUN)),
                "log_line": number,
                "runtime_exit_code": status_code,
                "runtime": RUNTIME,
                "limits": "Desktop interpreter; no physical Roku.",
            })
        assert status_code == 0
        summary = re.search(r"FAILURES=\s*(\d+)", log.read_text())
        assert summary and int(summary[1]) == failures
    return records


def main():
    """Emitir resultados y evidencia de cobertura por suite."""
    red_revision = (RUN / "receipts/red-revision.txt").read_text().split()[0]
    final_revision = (
        RUN / "receipts/green-revision.txt"
    ).read_text().split()[0]
    red = cases("red", red_revision)
    final = cases("final", final_revision)
    keys = [(item["suite"], item["case"]) for item in red]
    assert keys == [(item["suite"], item["case"]) for item in final]
    assert [item["expected"] for item in red] == [
        item["expected"] for item in final
    ]
    assert len(red) == len(final) == 247
    assert sum(item["status"] == "FAIL" for item in red) == 11
    assert all(item["status"] == "PASS" for item in final)
    coverage = {}
    for suite in SUITES:
        hits = json.loads(
            (RUN / "logs/final" / f"{suite}.json").read_text()
        )
        coverage[suite] = [
            {**identity(final_revision, f"{CHANNEL}/{path}"), **value}
            for path, value in hits.items()
        ]
    result = {
        "control": "XPR-COORD-W01-CHARACTERIZATION-0001-EXECUTION-0001",
        "assignment": "XPR-W01-A0001",
        "runtime": RUNTIME,
        "assertion_count": len(final),
        "red": {"pass": 236, "fail": 11, "cases": red},
        "final": {"pass": 247, "fail": 0, "cases": final},
        "source_coverage_by_suite": coverage,
        "coverage_granularity": "suite; not per assertion",
        "not_run": [
            {"case": "Exact Node/npm profile", "status": "NOT_RUN",
             "reason": "Original executables unavailable locally."},
            {"case": "Physical Roku event ordering, playback and audio",
             "status": "NOT_RUN", "reason": "No authorized device."},
            {"case": "Real Desktop transport and cross process lifecycle",
             "status": "NOT_RUN", "reason": "Transport mocked; R03/R04 reserved."},
        ],
    }
    (RUN / "case_results.json").write_text(
        json.dumps(result, ensure_ascii=False, indent=2) + "\n"
    )
    print("Verified assertions: RED 236 PASS / 11 FAIL; final 247 PASS.")


if __name__ == "__main__":
    main()

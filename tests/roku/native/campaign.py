"""Ejecuta una matriz de teclas supervisada y emite evidencia sin datos crudos."""
import json
from pathlib import Path
import time
from xml.etree import ElementTree as ET

from catalog import MATRIX, PROMPTS, REQUIREMENT, TASK
from ecp import KEYS
from provenance import NativeError
from timeline import MAX_GAP_MS

WAIT_LIMIT = 25
POLL = 0.5


def load_plan(path):
    """Admite sólo IDs y teclas; una ruta, título o URL nunca entra en resultados."""
    try:
        with path.open("rb") as handle:
            raw = handle.read(16385)
        if len(raw) > 16384:
            raise NativeError("key_plan_too_large")
        obj = json.loads(raw)
    except (OSError, ValueError, UnicodeError):
        raise NativeError("invalid_key_plan") from None
    if not isinstance(obj, dict) or set(obj) - set(MATRIX):
        raise NativeError("invalid_key_plan")
    for case_id, keys in obj.items():
        if (not isinstance(keys, list) or len(keys) > 18
                or any(not isinstance(key, str) or key not in KEYS - {"Home"} for key in keys)
                or (case_id == "RO-01" and keys)):
            raise NativeError("invalid_key_plan")
    return obj


def ask(question, input_fn=input):
    """Los textos introducidos se reducen a un vocabulario fijo."""
    try:
        value = input_fn(question + " [s/n/omitir]: ").strip().casefold()
    except EOFError:
        return None
    return {"s": True, "si": True, "sí": True, "n": False, "no": False}.get(value)


def app_matches(active, version):
    return active["development_slot"] and active["version"] == version


def wait_for(sample, predicate, *, timeout=WAIT_LIMIT, clock=time.monotonic, sleep=time.sleep):
    """Poll de sólo lectura; errores transitorios nunca repiten una tecla."""
    end = clock() + timeout
    last_error = None
    while clock() < end:
        try:
            current = sample()
            if predicate(current):
                return current
        except NativeError as exc:
            code = str(exc)
            if code not in {"ecp_transport_unavailable", "ecp_http_503", "ecp_http_502"}:
                raise
            last_error = code
        sleep(min(POLL, max(0, end - clock())))
    raise NativeError(last_error or "condition_timeout")


def position_advances(sample, *, wait=wait_for, clock=time.monotonic):
    """Exige avance dentro de un tramo continuo de observación."""
    first = last = sampled_at = None

    def reset():
        nonlocal first, last, sampled_at
        first = last = sampled_at = None

    def observe():
        try:
            return sample()
        except NativeError:
            reset()
            raise

    def check(value):
        nonlocal first, last, sampled_at
        position = value["position_ms"]
        if value["state"] == "error":
            raise NativeError("native_player_error")
        if value["state"] != "playing" or position is None:
            reset()
            return False
        now = clock()
        if sampled_at is None or not 0 < (now - sampled_at) * 1000 <= MAX_GAP_MS or position < last:
            first = position
        last, sampled_at = position, now
        return position - first >= 500

    final = wait(observe, check)
    return {"first_ms": first, "last": final}


def summarized_player(ecp, version):
    if not app_matches(ecp.active(), version):
        raise NativeError("development_app_not_foreground")
    return ecp.media()


def leased_press(ecp, version, key):
    if not app_matches(ecp.active(), version):
        raise NativeError("development_app_not_foreground")
    ecp.press(key)


def unique_decision(events, phase, codec=None):
    """No adjudica decisiones múltiples ni combina intentos por ventana."""
    rows = [event for event in events if event.get("kind") == "hls_decision"]
    attempts = {(row["attempt"], row["source_index"]) for row in rows}
    observed = [row for row in rows if row["phase"] == phase and
                (codec is None or row["codec"] == codec) and
                (phase != "deferred" or row["ordinal"] == 0)]
    return len(attempts) == 1 and len(observed) == 1


def automate(case_id, keys, ecp, console, version, *, waiting=wait_for,
             clock=time.monotonic, sleep=time.sleep):
    """Obtiene hechos de máquina; una observación incompleta nunca se aprueba."""
    started = clock()

    def media():
        return summarized_player(ecp, version)

    oracle = MATRIX[case_id]["oracle"]
    if oracle == "app":
        ecp.launch()
        waiting(ecp.active, lambda active: app_matches(active, version))
        return {"foreground_development_version": True}, console.since(started), None
    before = media()
    if before["state"] in {"playing", "buffering", "paused"}:
        raise NativeError("establish_idle_anchor_first")
    for key in keys:
        leased_press(ecp, version, key)
        sleep(0.2)

    result = {}
    reason = None
    if oracle in {"advance", "transport", "avc_selection", "hls_delegation"}:
        result["playback"] = position_advances(media, wait=waiting, clock=clock)
    if oracle == "transport":
        leased_press(ecp, version, "Play")
        result["pause"] = waiting(media, lambda p: p["state"] == "paused")
        leased_press(ecp, version, "Play")
        result["resume"] = position_advances(media, wait=waiting, clock=clock)
        # El seek es dependiente de la fuente, controles y estado del player.
    events = console.since(started)
    if oracle == "avc_selection":
        final = result["playback"]["last"]
        selected = unique_decision(events, "selected", "avc")
        result["effective_avc"] = final["video"] in {"avc", "avc1", "h264", "h.264", "mpeg4_10"}
        result["decision_avc_observed"] = selected
        native_video = any(e.get("kind") == "native_video" and e.get("state") == "playing"
                           and e.get("position_s", 0) > 0 for e in events)
        result["scenegraph_progress_observed"] = native_video
        if final["video"] is not None and not result["effective_avc"]:
            raise NativeError("unexpected_effective_video_codec")
        if not result["effective_avc"] or not selected or not native_video:
            reason = "variant_decision_or_codec_unverified"
    if oracle == "hls_rejection":
        def rejection(_):
            return any(e.get("phase") == "incompatible" for e in console.since(started))

        if console.connected.is_set():
            try:
                waiting(media, rejection, timeout=10)
            except NativeError as exc:
                if str(exc) != "condition_timeout":
                    raise
        events = console.since(started)
        reason = None if unique_decision(events, "incompatible") else "rejection_not_observable_or_ambiguous"
    if oracle == "hls_delegation":
        reason = None if unique_decision(events, "deferred") else "group_handling_not_observable_or_ambiguous"
    return result, events, reason


def qualify(case_id, keys, ecp, console, version, *, interactive, input_fn=input):
    row = {"case": case_id, "requirement": REQUIREMENT, "task": TASK,
           "status": "NOT_RUN", "reason": "no_calibrated_keys", "observed": {},
           "console": [], "human": {name: None for name in MATRIX[case_id]["human"]}}
    if case_id != "RO-01":
        if not keys:
            return row
        if not interactive or ask(
                f"{case_id}: ¿canal de prueba en el punto inicial calibrado y fuente autorizada?",
                input_fn) is not True:
            row["reason"] = "operator_anchor_not_confirmed"
            return row
    started = time.monotonic()
    try:
        facts, events, reason = automate(case_id, keys or [], ecp, console, version)
        row["observed"], row["console"] = facts, events
        if interactive:
            for item in row["human"]:
                row["human"][item] = ask(PROMPTS[item], input_fn)
        marks = row["human"].values()
        if any(e.get("kind") == "native_assertion" and e.get("outcome") == "FAIL" for e in events):
            row.update(status="FAIL", reason="in_app_assertion_failed")
        elif False in marks:
            row.update(status="FAIL", reason="operator_criterion_not_met")
        elif reason:
            row.update(status="REVIEW", reason=reason)
        elif None in marks:
            row.update(status="REVIEW", reason="human_observation_pending")
        else:
            row.update(status="PASS", reason="all_case_criteria_observed")
    except NativeError as exc:
        code = str(exc)
        confirmed_error = code in {"native_player_error", "unexpected_effective_video_codec"}
        row.update(status="FAIL" if confirmed_error else "REVIEW", reason=code,
                   console=console.since(started))
    return row


def emit(out, report):
    """JUnit separa fallo observado de REVIEW y NOT_RUN."""
    out.mkdir(exist_ok=False, parents=True)
    rows = report["cases"]
    # La captura no es un caso físico. Exponga REVIEW sin contabilizar PASS.
    if report.get("mode") == "monitor" and report.get("monitor", {}).get("capture_status") == "REVIEW":
        rows = [*rows, {"case": "monitor-console-capture", "task": report["task"],
                        "status": "REVIEW", "reason": report["monitor"]["capture_reason"]}]
    suite = ET.Element("testsuite", {"name": "roku-native-c06", "tests": str(len(rows)),
                       "failures": str(sum(row["status"] == "FAIL" for row in rows)),
                       "skipped": str(sum(row["status"] in {"REVIEW", "NOT_RUN"} for row in rows)),
                       "errors": "0"})
    for row in rows:
        case = ET.SubElement(suite, "testcase", {"name": row["case"], "classname": row["task"]})
        status = row["status"]
        if status == "FAIL":
            ET.SubElement(case, "failure", {"message": row["reason"]})
        elif status in {"NOT_RUN", "REVIEW"}:
            ET.SubElement(case, "skipped", {"message": status + ": " + row["reason"]})
    (out / "results.json").write_text(json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    ET.ElementTree(suite).write(out / "junit.xml", encoding="utf-8", xml_declaration=True)

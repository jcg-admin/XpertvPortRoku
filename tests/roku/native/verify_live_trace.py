"""Revisa únicamente el alcance de una traza saneada LAB C06 ya capturada."""
import argparse
import json
from pathlib import Path

from provenance import NativeError
from timeline import MAX_GAP_MS

LAB_VERSION = "2.0.154"
MAX_REPORT_BYTES = 8 * 1024 * 1024
MAX_CONSOLE_ROWS = 1024
MAX_ATTEMPT_ROWS = 180
ATTEMPT_LIMIT_MS = 90000
MONITOR_EVENTS = frozenset(("source_start", "state", "state_mismatch", "sample",
                            "buffer", "download", "shown", "hidden", "limit"))
TERMINAL_EVENTS = frozenset(("hidden", "limit"))


def lab_identity(report):
    """Vincula el expediente a la referencia local, no al ZIP instalado."""
    record = json.loads(Path(__file__).with_name("packages.json").read_bytes())[LAB_VERSION]
    expected = {key: record[key] for key in ("name", "sha256", "revision", "receipt_revision")}
    expected.update(version=LAB_VERSION, entries=69)
    if (report.get("schema") != "xpr_roku_native_v1" or report.get("mode") != "monitor"
            or report.get("physical_acceptance") != "not_adjudicated"
            or report.get("artifact") != expected):
        raise NativeError("live_trace_identity_mismatch")


def observe_playback(entry, row, event, elapsed):
    """Separa actividad de descarga, estado y avance sin inferir cuadros."""
    evidence = entry["playback_observations"]
    if event == "download" and type(row.get("download_status")) is int and row["download_status"] == 0:
        evidence["download_status_zero_count"] += 1
    percentage = row.get("buffer_pct")
    if event in ("sample", "buffer") and type(percentage) is int and 0 <= percentage <= 100:
        prior = evidence["peak_buffer_pct"]
        evidence["peak_buffer_pct"] = percentage if prior is None else max(prior, percentage)
    state = row.get("state")
    if event in ("sample", "state") and state == "playing":
        evidence["playing_state_observed"] = True
    if event in ("state_mismatch", "hidden", "limit") or (
            event in ("sample", "state", "buffer") and state not in (None, "playing")):
        entry["previous_playing_position"] = None
    if event != "sample":
        return
    position = row.get("position_s")
    previous = entry["previous_playing_position"]
    if state != "playing" or type(position) is not int or not 0 <= position <= 31536000:
        entry["previous_playing_position"] = None
        return
    if previous is not None and 0 < elapsed - previous[0] <= MAX_GAP_MS and position > previous[1]:
        evidence["playing_position_advances"] += 1
    entry["previous_playing_position"] = (elapsed, position)


def summarize(report):
    """Cuenta la integridad de la secuencia, sin adjudicar reproducción."""
    lab_identity(report)
    monitor = report.get("monitor")
    services = report.get("services")
    if not isinstance(monitor, dict) or not isinstance(services, dict):
        raise NativeError("live_trace_invalid_report")
    rows = monitor.get("console")
    if not isinstance(rows, list) or len(rows) > MAX_CONSOLE_ROWS:
        raise NativeError("live_trace_invalid_report")
    attempts = {}
    previous = 0
    incomplete_prefix = False
    for row in rows:
        if not isinstance(row, dict):
            raise NativeError("live_trace_invalid_report")
        if row.get("kind") != "live_probe":
            continue
        attempt = row.get("attempt")
        elapsed = row.get("elapsed_ms")
        event = row.get("event")
        if (type(attempt) is not int or not 1 <= attempt <= 2147483647
                or type(elapsed) is not int or not 0 <= elapsed <= 120000
                or not isinstance(event, str) or event not in MONITOR_EVENTS):
            raise NativeError("live_trace_invalid_row")
        if attempt < previous:
            raise NativeError("live_trace_attempt_regressed")
        if attempt not in attempts:
            if previous and attempt != previous + 1:
                incomplete_prefix = True
            attempts[attempt] = {"attempt": attempt, "rows": 0, "started": event == "source_start",
                                 "last_elapsed_ms": elapsed, "terminal": None,
                                 "previous_playing_position": None,
                                 "playback_observations": {
                                     "playing_state_observed": False, "peak_buffer_pct": None,
                                     "download_status_zero_count": 0, "playing_position_advances": 0,
                                 }}
        entry = attempts[attempt]
        if (elapsed < entry["last_elapsed_ms"] or entry["terminal"] is not None
                or (entry["rows"] and event == "source_start")):
            raise NativeError("live_trace_event_order_invalid")
        entry["rows"] += 1
        entry["last_elapsed_ms"] = elapsed
        if (entry["rows"] > MAX_ATTEMPT_ROWS
                or (event != "limit" and (elapsed >= ATTEMPT_LIMIT_MS
                                           or entry["rows"] == MAX_ATTEMPT_ROWS))
                or (event == "limit" and elapsed < ATTEMPT_LIMIT_MS
                    and entry["rows"] < MAX_ATTEMPT_ROWS and entry["started"])):
            raise NativeError("live_trace_attempt_budget_invalid")
        if event in TERMINAL_EVENTS:
            entry["terminal"] = event
        observe_playback(entry, row, event, elapsed)
        previous = attempt
    complete = bool(attempts) and not incomplete_prefix and all(
        item["started"] and item["terminal"] is not None for item in attempts.values()
    )
    if (monitor.get("interrupted") is not False or services.get("console_connected") is not True
            or services.get("console_disconnected") is not False or len(rows) == MAX_CONSOLE_ROWS):
        complete = False
    for item in attempts.values():
        del item["previous_playing_position"]
    return {
        "trace": "bounded_trace_observed" if complete else "review_incomplete_trace",
        "attempts": list(attempts.values()),
        "installed_identity": "not_established",
        "physical_acceptance": "not_adjudicated",
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("results", type=Path)
    args = parser.parse_args()
    try:
        with args.results.open("rb") as handle:
            payload = handle.read(MAX_REPORT_BYTES + 1)
        if len(payload) > MAX_REPORT_BYTES:
            raise NativeError("live_trace_report_too_large")
        report = json.loads(payload)
        if not isinstance(report, dict):
            raise NativeError("live_trace_invalid_report")
        outcome = summarize(report)
    except (OSError, ValueError):
        parser.exit(2, "live_trace_invalid_report\n")
    except NativeError as exc:
        parser.exit(2, f"{exc}\n")
    print(json.dumps(outcome, indent=2))
    return 0 if outcome["trace"] == "bounded_trace_observed" else 3


if __name__ == "__main__":
    raise SystemExit(main())

"""Observa el canal instalado mientras Dirección navega; no envía teclas."""

import json
import time

from campaign import app_matches
from provenance import NativeError
from timeline import playback_windows


def sample_foreground(ecp, version):
    """Distingue primer plano de versión no verificable, sin registrar app ajena."""
    active = ecp.active()
    if not active["development_slot"]:
        return "other"
    if app_matches(active, version):
        return "expected"
    return "version_unavailable" if active["version"] is None else "different_version"


def follow(ecp, console, version, seconds, *, observe_slot=False,
           clock=time.monotonic, sleep=time.sleep, output=print):
    start = clock()
    deadline = start + seconds
    samples = []
    media_receipt_offsets = {}
    interrupted = False
    next_slot = start
    media_forbidden = False
    slot_forbidden = False
    try:
        while clock() < deadline:
            sample = {"elapsed_ms": int((clock() - start) * 1000)}
            try:
                foreground = sample_foreground(ecp, version) if ecp is not None else "not_queried"
            except NativeError as exc:
                foreground = "unavailable"
                sample["foreground_issue"] = str(exc)
            if clock() >= deadline:
                break
            sample["foreground"] = foreground
            sample["expected_app_foreground"] = (None if foreground in {"unavailable", "not_queried"}
                                                 else foreground == "expected")
            if foreground == "expected" and not media_forbidden:
                try:
                    player = ecp.media()
                    observed = clock()
                    if observed > deadline:
                        break
                    sample["player"] = player
                    offset = (observed - start) * 1000
                    media_receipt_offsets[len(samples)] = offset
                    sample["media_elapsed_ms"] = int(offset)
                except NativeError as exc:
                    if clock() > deadline:
                        break
                    sample["player_issue"] = str(exc)
                    media_forbidden = str(exc) == "ecp_http_403"
            if observe_slot and ecp is not None and not slot_forbidden and clock() >= next_slot and clock() < deadline:
                try:
                    sample["dev_slot"] = "listed" if ecp.has_development_slot() else "not_listed"
                except NativeError as exc:
                    sample["dev_slot"] = "unavailable"
                    sample["slot_issue"] = str(exc)
                    slot_forbidden = str(exc) == "ecp_http_403"
                finally:
                    next_slot = clock() + 5
            # No se retienen XML ni trazas originales. Se limita a una hora/3600 filas.
            samples.append(sample)
            output(json.dumps(sample, ensure_ascii=False), flush=True)
            sleep(min(1, max(0, deadline - clock())))
    except KeyboardInterrupt:
        interrupted = True
    console_receipt_offsets = []
    rows, timeline = console.snapshot_since(start, min(deadline, clock()),
                                            receipt_offsets=console_receipt_offsets)
    windows = playback_windows(samples, timeline, media_receipt_offsets=media_receipt_offsets,
                               console_receipt_offsets=console_receipt_offsets)
    return {"status": "observed_not_adjudicated", "interrupted": interrupted, "console_only": ecp is None,
            "media_query_stopped_403": media_forbidden, "slot_query_stopped_403": slot_forbidden,
            "samples": samples, "playback_windows": windows,
            "console": rows, "console_timeline": timeline}


def capture_disposition(monitor, services):
    """Distingue captura utilizable de aceptación física, que no se decide aquí."""
    if monitor["interrupted"]:
        return "console_capture_interrupted", 3
    if not services["console_connected"]:
        return "console_connection_not_established", 2
    if services["console_disconnected"]:
        return "console_connection_lost", 3
    if not monitor["console"]:
        return "no_sanitized_console_events_captured", 3
    return "console_events_observed", 0

"""Resume observaciones de ECP sin inferir continuidad entre muestras."""

MAX_GAP_MS = 3500
MIN_STATIONARY_MS = 3000


def playback_windows(samples, console_timeline=()):
    """Agrupa estados observados; corta cuando falta visibilidad del reproductor."""
    # El reloj es de recepción; sólo separa observaciones, no prueba causalidad.
    boundaries = iter(sorted(row["elapsed_ms"] for row in console_timeline
                             if (row.get("kind") == "play_intent"
                                 or (row.get("kind") == "live_probe"
                                     and row.get("event") in ("source_start", "hidden")))
                             and type(row.get("elapsed_ms")) is int))
    boundary = next(boundaries, None)
    windows = []
    window = None
    previous_ms = None
    seen_playing = False
    last_position = None
    for sample in samples:
        player = sample.get("player")
        at = sample.get("media_elapsed_ms")
        if (not player or player.get("state") in (None, "unknown")
                or type(at) is not int or at < 0 or sample.get("player_issue")
                or sample.get("foreground", "expected") != "expected"):
            window = previous_ms = last_position = None
            seen_playing = False
            continue
        while boundary is not None and boundary <= at:
            if previous_ms is None or boundary >= previous_ms:
                window = last_position = None
                seen_playing = False
            boundary = next(boundaries, None)
        state = player["state"]
        position = player.get("position_ms")
        if previous_ms is not None and not 0 < at - previous_ms <= MAX_GAP_MS:
            window = last_position = None
            seen_playing = False
        if window is None or window["state"] != state:
            window = {"state": state, "first_ms": at, "last_ms": at, "samples": 0,
                      "positions": 0, "advances": 0, "position_resets": 0}
            if state == "buffering":
                window["context"] = "after_playing_observed" if seen_playing else "no_prior_playing_observed"
            windows.append(window)
            last_position = None
        if state == "playing":
            seen_playing = True
        elif state in ("idle", "closed", "finished", "stopped", "error"):
            seen_playing = False
        window["last_ms"] = at
        window["samples"] += 1
        if position is None:
            last_position = None
        else:
            window["positions"] += 1
            if last_position is not None:
                window["advances"] += position > last_position
                window["position_resets"] += position < last_position
            last_position = position
        if state == "error" and player.get("error_code") is not None:
            window["last_error_code"] = player["error_code"]
        previous_ms = at
    for window in windows:
        if window["state"] == "playing":
            window["same_position_observed"] = (
                window["last_ms"] - window["first_ms"] >= MIN_STATIONARY_MS
                and window["positions"] == window["samples"] >= 3
                and window["advances"] == window["position_resets"] == 0
            )
    return windows

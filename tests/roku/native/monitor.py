"""Observa el canal instalado mientras Dirección navega; no envía teclas."""

import json
import time

from campaign import app_matches
from provenance import NativeError


def follow(ecp, console, version, seconds, *, clock=time.monotonic, sleep=time.sleep, output=print):
    start = clock()
    deadline = start + seconds
    samples = []
    interrupted = False
    try:
        while clock() < deadline:
            sample = {"elapsed_ms": int((clock() - start) * 1000)}
            try:
                active = ecp.active()
                sample["expected_app_foreground"] = app_matches(active, version)
                if sample["expected_app_foreground"]:
                    sample["player"] = ecp.media()
            except NativeError as exc:
                sample["issue"] = str(exc)
            # No se retienen XML ni trazas originales. Se limita a una hora/3600 filas.
            samples.append(sample)
            output(json.dumps(sample, ensure_ascii=False), flush=True)
            sleep(min(1, max(0, deadline - clock())))
    except KeyboardInterrupt:
        interrupted = True
    return {"status": "observed_not_adjudicated", "interrupted": interrupted,
            "samples": samples, "console": console.since(start)}

"""Captura sólo campos permitidos; un original de consola nunca se persiste."""
from collections import deque
import json
import re
import socket
import threading
import time

CODECS = {"avc", "hevc", "av1", "vp9", "unknown"}
RESULTS = {"discovered", "rejected", "selected", "deferred", "unverified", "incompatible"}
CAUSES = {"declared", "hardware", "quality", "external_group", "origin",
          "compatible", "unknown_codec", "transport", "no_compatible"}


def parse_line(line):
    """No devuelve texto crudo, URLs, mediaCode, serial, headers ni rutas."""
    if line == "XPR_NATIVE_VOD_HANDOFF":
        return {"kind": "vod_handoff"}
    # Las marcas anteriores conservan el recorte de espacios de consola.
    line = line.strip()
    if line.startswith("XPR_VOD_TRACE "):
        return vod_provider_trace(line.removeprefix("XPR_VOD_TRACE "))
    if line.startswith("XPR_LAB_LIFECYCLE "):
        return lab_lifecycle_line(line.removeprefix("XPR_LAB_LIFECYCLE "))
    if line.startswith("XPR_NATIVE_CAUSE "):
        return live_cause_line(line.removeprefix("XPR_NATIVE_CAUSE "))
    if line.startswith("XPR_NATIVE_LIVE "):
        return live_probe_line(line.removeprefix("XPR_NATIVE_LIVE "))
    kinds = ("CAPABILITY", "ASSERT", "VIDEO", "NOTICE")
    for key in kinds:
        prefix = "XPR_NATIVE_" + key + " "
        if not line.startswith(prefix):
            continue
        try:
            obj = json.loads(line.removeprefix(prefix), object_pairs_hook=unique_json_object)
        except ValueError:
            return None
        if not isinstance(obj, dict):
            return None
        if key == "CAPABILITY" and obj.get("codec") in ("avc", "hevc", "av1") and obj.get("supported") in ("yes", "no", "unknown"):
            return {"kind": "native_capability", "codec": obj["codec"], "supported": obj["supported"]}
        if key == "ASSERT" and obj.get("check") in ("mixed_manifest", "device_variant_gate") and obj.get("outcome") in ("PASS", "FAIL", "REVIEW"):
            return {"kind": "native_assertion", "check": obj["check"], "outcome": obj["outcome"]}
        if key == "NOTICE" and obj.get("code") in ("VOD-005", "VOD-002"):
            return {"kind": "native_notice", "code": obj["code"]}
        if key == "VIDEO" and obj.get("state") in ("none", "buffering", "playing", "paused", "finished", "stopped", "error", "stopping"):
            event = {"kind": "native_video", "state": obj["state"]}
            for field, maximum in (("position_s", 31536000), ("error_code", 999999999)):
                if type(obj.get(field)) is int and -maximum <= obj[field] <= maximum:
                    if field != "position_s" or obj[field] >= 0:
                        event[field] = obj[field]
            return event
        return None
    if line.startswith("XPR_NATIVE_VARIANT "):
        try:
            data = json.loads(line.removeprefix("XPR_NATIVE_VARIANT "))
        except (ValueError, TypeError):
            return None
        if not isinstance(data, dict):
            return None
        phase, codec, cause = (data.get(k) for k in ("phase", "codec", "cause"))
        n, attempt = data.get("ordinal"), data.get("attempt")
        source = data.get("source_index", 0)
        if (not all(isinstance(x, str) for x in (phase, codec, cause))
                or phase not in RESULTS or codec not in CODECS or cause not in CAUSES
                or type(n) is not int or not 0 <= n <= 128
                or type(attempt) is not int or not 0 <= attempt <= 999999999
                or type(source) is not int or not 0 <= source <= 127):
            return None
        return {"kind": "hls_decision", "phase": phase, "codec": codec,
                "cause": cause, "ordinal": n, "attempt": attempt, "source_index": source}
    if line == "[XuperVOD] No playable variants found":
        return {"kind": "vod_selection_empty"}
    if re.match(r"^\[XuperVideo\] state=playing mode=\s*vod(?=\s|$)", line):
        return {"kind": "vod_player_event", "state": "playing"}
    if line.startswith("[XuperVOD] variant code="):
        match = re.search(r"\bcodec=\s*(H\.264/AVC|H\.265/HEVC|AV1|VP9)\s+fmt=\s*(hls|mp4|ts|dash|mkv)\b", line)
        if match:
            return {"kind": "metadata_hint", "codec": match[1], "format": match[2]}
    if line.startswith("[XuperPlay]"):
        intent = re.match(r"^\[XuperPlay\] isLive=\s*(true|false)\s+"
                          r"fmt=\s*(hls|mp4|ts|dash|mkv|smooth|unknown)(?=\s|$)", line, re.I)
        if intent:
            kind = "live_play_intent" if intent[1].lower() == "true" else "play_intent"
            return {"kind": kind, "format": intent[2].lower()}
    if line.startswith("[XuperVideo]"):
        live_state = re.match(r"^\[XuperVideo\] state=(playing|error) mode=\s*live\b", line)
        if live_state:
            event = {"kind": "live_player_event", "state": live_state[1]}
            err = re.search(r"\berrCode=\s*(-?\d{1,9})(?=\s|$)", line)
            if live_state[1] == "error" and err:
                event["error_code"] = int(err[1])
            return event
    if line.startswith("[XuperVideo]"):
        match = re.search(r"\b(?:code|errCode|errorCode)\s*[=:]?\s*(-?\d{1,9})\b", line, re.I)
        if match:
            return {"kind": "player_error", "code": int(match[1])}
    # Las categorías son morfología estable, nunca la línea de diagnóstico.
    if re.search(r"syntax error|compile error|compilation failed|error compiling", line, re.I):
        return {"kind": "compile_failure"}
    if re.search(r"^runtime error|^BRIGHTSCRIPT: ERROR|^\*\*\* ERROR", line, re.I):
        return {"kind": "runtime_error"}
    if line in ("[XuperVOD] VOD-005", "[XuperVideo] VOD-005"):
        return {"kind": "incompatible_notice"}
    return None



def unique_json_object(pairs):
    """Rechaza claves repetidas en marcas estructuradas de consola."""
    fields = {}
    for key, value in pairs:
        if key in fields:
            raise ValueError("duplicate_console_field")
        fields[key] = value
    return fields


def vod_provider_trace(payload):
    """Proyecta enums y conteos; no persiste el cuerpo del evento."""
    if len(payload) > 4096:
        return None
    try:
        raw = json.loads(payload, object_pairs_hook=unique_json_object)
    except (ValueError, RecursionError):
        return None
    if not isinstance(raw, dict) or not isinstance(raw.get("stage"), str):
        return None
    stage = raw["stage"]
    if stage == "probe":
        event = {"kind": "vod_provider_trace", "stage": "probe"}
        sample = raw.get("sample")
        if sample == "hls" and raw.get("protocol") == "hls" and raw.get("map") in ("present", "absent"):
            return {**event, "sample": sample, "protocol": "hls", "map": raw["map"]}
        container = raw.get("container")
        if sample == "range" and isinstance(container, str):
            compatible = {"mpegts": ("transport_tables",), "iso_bmff": ("file_type",),
                          "fmp4": ("fragment_init", "fragment_media"), "unknown": ("none",)}
            if raw.get("structure") in compatible.get(container, ()):
                return {**event, "sample": sample, "container": container, "structure": raw["structure"]}
        return None
    codec = ("avc", "hevc", "av1", "vp9", "mpeg2", "unknown")
    formats = ("mp4", "hls", "ts", "dash", "mkv", "smooth", "unknown")
    results = ("accepted", "invalid_response", "request_error")
    rules = {
        "detail": {
            "result": (*results, "retry"),
            "description": bool,
            "synopsis": bool,
            "chosen": ("none", "description", "desc", "synopsis", "summary",
                       "shortDescription", "introduce", "introduction", "plot",
                       "programDesc", "brief", "story", "remark", "overview",
                       "programUpdateContent"),
            "source": ("none", "detail", "catalog"),
            "directory_received": range(0, 100001),
            "directory_admitted": range(0, 100001),
            "episodes_received": range(0, 100001),
            "episodes_admitted": range(0, 100001),
        },
        "season": {
            "result": results,
            "received": range(0, 100001),
            "admitted": range(0, 100001),
        },
        "cdn": {"http_status": range(100, 600),
                "mime": ("mp4", "hls", "ts", "dash", "mkv", "non_media", "unknown")},
        "handoff": {"codec": codec, "format": formats},
        "video": {
            "state": ("buffering", "playing", "paused", "error", "finished", "stopped", "closed"),
            "codec": codec,
            "audio_codec": ("aac", "ac3", "eac3", "mp3", "opus", "vorbis", "flac", "pcm", "unknown"),
        },
    }.get(stage)
    if rules is None:
        return None
    event = {"kind": "vod_provider_trace", "stage": stage}
    for name, rule in rules.items():
        value = raw.get(name)
        if rule is bool:
            if type(value) is not bool:
                return None
        elif isinstance(rule, range):
            if type(value) is not int or value not in rule:
                return None
        elif not isinstance(value, str) or value not in rule:
            return None
        event[name] = value
    for received, admitted in (("directory_received", "directory_admitted"),
                               ("episodes_received", "episodes_admitted"), ("received", "admitted")):
        if received in event and event[admitted] > event[received]:
            return None
    return event


def lab_lifecycle_line(payload):
    """La ruta y la razón son observaciones; no adjudican menú ni instalación."""
    try:
        raw = json.loads(payload, object_pairs_hook=unique_json_object)
    except ValueError:
        return None
    if not isinstance(raw, dict):
        return None
    source, reason = raw.get("launch_source"), raw.get("previous_exit")
    if (source not in ("home", "home_menu", "external_control", "developer_autorun",
                       "debug_server", "absent", "unrecognized")
            or reason not in ("user_navigation", "brightscript_crash", "os_unknown",
                              "user_or_system_shutdown", "resource_exit",
                              "brightscript_timeout", "absent", "unrecognized")):
        return None
    return {"kind": "lab_lifecycle", "launch_source": source, "previous_exit": reason}

def live_cause_line(payload):
    """Sólo admite causas instrumentadas y correladores locales."""
    try:
        raw = json.loads(payload)
    except ValueError:
        return None
    phases = ("stop_channel_change", "stop_player_control", "stop_terminal_reset",
              "play_proxy_ready", "play_proxy_error_direct", "play_video_alternate",
              "arm_startup", "arm_buffering", "fire_startup", "fire_buffering",
              "queue_timeout_startup", "queue_timeout_buffering", "queue_codec",
              "queue_error", "queue_interrupted", "retry_channel", "advance_channel",
              "stop_recovery_exhausted", "stop_close_view")
    if not isinstance(raw, dict) or raw.get("phase") not in phases:
        return None
    row = {"kind": "live_cause", "phase": raw["phase"]}
    for name in ("generation", "attempt"):
        value = raw.get(name)
        if type(value) is not int or not 0 <= value <= 2147483647:
            return None
        row[name] = value
    return row


def live_probe_line(payload):
    """Conserva sólo campos del perfil temporal, sin datos del proveedor."""
    try:
        raw = json.loads(payload)
    except ValueError:
        return None
    kinds = ("source_start", "state", "state_mismatch", "sample", "buffer",
             "download", "shown", "hidden", "limit")
    if not isinstance(raw, dict) or raw.get("kind") not in kinds:
        return None
    result = {"kind": "live_probe", "event": raw["kind"]}
    for field, low, high in (("attempt", 1, 2147483647), ("elapsed_ms", 0, 120000)):
        if type(raw.get(field)) is not int or not low <= raw[field] <= high:
            return None
        result[field] = raw[field]
    if raw["kind"] in ("source_start", "state_mismatch", "shown", "hidden", "limit"):
        return result
    if raw.get("state") in ("none", "buffering", "playing", "paused", "finished",
                            "stopped", "error", "stopping"):
        result["state"] = raw["state"]
    for field, low, high in (("position_s", 0, 31536000), ("error_code", -999999999, 999999999),
                             ("buffer_pct", 0, 100), ("download_status", -999999999, 999999999),
                             ("segment_seq", 0, 2147483647)):
        if type(raw.get(field)) is int and low <= raw[field] <= high:
            result[field] = raw[field]
    if type(raw.get("underrun")) is bool:
        result["underrun"] = raw["underrun"]
    if raw["kind"] == "sample" and result.get("state") == "playing":
        for field in ("audio_render_advanced", "video_render_advanced"):
            if type(raw.get(field)) is bool:
                result[field] = raw[field]
    return result


class Console:
    """Una conexión sólo de lectura; no envía comandos ni persiste originales."""
    def __init__(self, host):
        self.host = host
        self.events = deque(maxlen=1024)
        self.stop = threading.Event()
        self.connected = threading.Event()
        self.lost = False
        self.connect_issue = None
        self.lock = threading.Lock()
        self.thread = threading.Thread(target=self._listen, daemon=True)

    def __enter__(self):
        self.thread.start()
        self.connected.wait(1.6)
        return self

    def __exit__(self, *exc):
        self.stop.set()
        self.thread.join(2.1)

    def since(self, earliest):
        with self.lock:
            return [event for instant, event in self.events if instant >= earliest]

    def timed_since(self, earliest):
        """Alinea categorías saneadas con el reloj monotónico del monitor."""
        return self.snapshot_since(earliest)[1]

    def snapshot_since(self, earliest, latest=None, *, receipt_offsets=None):
        """Proyecta ambas vistas de un solo corte de recepción."""
        with self.lock:
            entries = [
                (instant, dict(event)) for instant, event in self.events
                if instant >= earliest and (latest is None or instant <= latest)
            ]
        console = []
        timeline = []
        for instant, event in entries:
            console.append(event)
            timed = dict(event)
            if event.get("kind") == "live_probe":
                timed["attempt_elapsed_ms"] = event["elapsed_ms"]
            offset = (instant - earliest) * 1000
            if receipt_offsets is not None:
                receipt_offsets.append(offset)
            timed["elapsed_ms"] = int(offset)
            timeline.append(timed)
        return console, timeline

    def _listen(self):
        try:
            with socket.create_connection((self.host, 8085), timeout=1.5) as conn:
                conn.settimeout(0.4)
                self.connected.set()
                buf = b""
                dropping = False
                while not self.stop.is_set():
                    try:
                        chunk = conn.recv(4096)
                    except TimeoutError:
                        continue
                    if not chunk:
                        self.lost = not self.stop.is_set()
                        return
                    parts = chunk.split(b"\n")
                    for i, part in enumerate(parts):
                        if not dropping and len(buf) + len(part) <= 8192:
                            buf += part
                        else:
                            dropping = True
                        if i < len(parts) - 1:
                            if not dropping:
                                row = parse_line(buf.decode("utf-8", "replace").removesuffix("\r"))
                                if row:
                                    with self.lock:
                                        self.events.append((time.monotonic(), row))
                            buf = b""
                            dropping = False
        except OSError as exc:
            self.lost = self.connected.is_set()
            if not self.lost:
                if isinstance(exc, TimeoutError):
                    self.connect_issue = "connect_timeout"
                elif isinstance(exc, ConnectionRefusedError):
                    self.connect_issue = "connect_refused"
                else:
                    self.connect_issue = "connect_unavailable"

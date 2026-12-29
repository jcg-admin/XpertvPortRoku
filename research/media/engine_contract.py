"""Contrato experimental de jobs con fixtures locales de un Linux genérico."""

import re


OUTPUT = "avc-aac-mp4"
IDENTIFIER = re.compile(r"[a-z0-9][a-z0-9-]{0,63}", re.ASCII)
HEX_DIGEST = re.compile(r"[0-9a-f]{64}", re.ASCII)
REQUEST_FIELDS = {"version", "job_id", "fixture_id", "output", "audio_ids", "subtitle_ids"}
RESULT_FIELDS = {
    "version", "job_id", "state", "output", "artifact_sha256", "audio_ids",
    "subtitle_ids", "decoded_video_frames", "runtime",
}


def check_envelope(record, fields):
    """Rechaza campos libres, versiones ambiguas y perfiles no incluidos."""
    if not isinstance(record, dict) or set(record) != fields:
        raise ValueError("Unexpected job fields")
    if type(record["version"]) is not int or record["version"] != 1:
        raise ValueError("Unsupported job version")
    if record["output"] != OUTPUT:
        raise ValueError("Unsupported output profile")
    check_identifier(record["job_id"])


def check_identifier(value):
    if not isinstance(value, str) or not IDENTIFIER.fullmatch(value):
        raise ValueError("Invalid logical identifier")


def track_ids(value):
    """Valida identidades estables sin deducirlas del orden de pistas."""
    if not isinstance(value, list) or len(value) > 16:
        raise ValueError("Invalid track inventory")
    for identifier in value:
        check_identifier(identifier)
    ids = set(value)
    if len(ids) != len(value):
        raise ValueError("Duplicate track identity")
    return sorted(ids)


def parse_request(record):
    """Devuelve una copia normalizada sin rutas, instrucciones ni credenciales."""
    check_envelope(record, REQUEST_FIELDS)
    check_identifier(record["fixture_id"])
    return dict(record, audio_ids=track_ids(record["audio_ids"]),
                subtitle_ids=track_ids(record["subtitle_ids"]))


def accepted_result(job, record):
    """Valida correlación; no sustituye el cotejo del archivo o sus pistas."""
    job = parse_request(job)
    check_envelope(record, RESULT_FIELDS)
    if record["job_id"] != job["job_id"] or record["state"] != "ready":
        raise ValueError("Result is not ready for this job")
    if record["runtime"] not in ("linux-host", "linux-emulated"):
        raise ValueError("Unknown evidence lane")
    digest = record["artifact_sha256"]
    if not isinstance(digest, str) or not HEX_DIGEST.fullmatch(digest):
        raise ValueError("Invalid evidence digest")
    frames = record["decoded_video_frames"]
    if type(frames) is not int or frames < 1:
        raise ValueError("No decoded frames")
    parsed = dict(record, audio_ids=track_ids(record["audio_ids"]),
                  subtitle_ids=track_ids(record["subtitle_ids"]))
    if any(parsed[key] != job[key] for key in ("audio_ids", "subtitle_ids")):
        raise ValueError("Result does not preserve the requested tracks")
    return parsed

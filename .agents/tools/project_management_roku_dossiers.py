"""Verifica la autoridad y los originales de los expedientes Roku AS-IS."""

import json
from pathlib import PurePosixPath

import project_management_reconciliation as audit
from project_management_scoped_termination import pinned, require

REVISION = "507abdf6a521c515f83aeaaf4d85dfdf0ff8888c"
WORKSPACE = ".agents/workspace"
AUTHORITY = (f"{WORKSPACE}/agent-engineering/runs/coord-operational-review/"
             "dispatch_contracts/XPR-COORD-W01-ASIS-0001-task-contract.json")
FAMILIES = {
    "R01": "hls-characterization",
    "R03": "resource-lifecycle",
    "R05": "audio-equivalence",
}
# Cantidades de archivos, referencias históricas y localizadores por expediente.
POPULATIONS = {
    "R01-01": (7, 2, 9),
    "R01-02": (7, 3, 9),
    "R03-01": (7, 5, 9),
    "R03-02": (8, 4, 10),
    "R05-01": (7, 5, 9),
    "R05-02": (8, 4, 12),
}


def dossier_path(task_id):
    """Resuelve un expediente sin buscar coincidencias ni sustituir objetos."""
    short = task_id.removeprefix("XPR-TSK-ASIS-")
    return f"{WORKSPACE}/{FAMILIES[short[:3]]}/runs/w01-as-is-0001/{task_id}"


def historical_path(path):
    """Aplica únicamente la relocalización institucional de estos originales."""
    trail = PurePosixPath(path).relative_to("research/worker01")
    increment, *parts = trail.parts
    relative = "/".join(parts)
    if increment == "inc-0013":
        return f"{WORKSPACE}/audio-equivalence/runs/audio-observation-{increment}/{relative}"
    return f"{WORKSPACE}/playback-lifecycle/runs/playback-contracts-{increment}/{relative}"


def verify(root, task, spec, receipt):
    """Contrasta criterios, referencias y alcance sin repetir campañas."""
    key = task["id"]
    short = key.removeprefix("XPR-TSK-ASIS-")
    item = receipt["tasks"][key]
    require(receipt["revision"] == REVISION and receipt["executions_added"] == 0
            and receipt["physical_qualification"] is False
            and item["boundary"] == spec["boundary"]
            and spec["scope"] == "documentary_deliverable", key)
    require(receipt["authority"]["path"] == AUTHORITY, key)
    authority = json.loads(pinned(root, receipt["authority"], REVISION))
    original = audit.index_unique(authority["tasks"])[key]
    require(task["acceptance"] == item["criteria"] == original["acceptance"]
            and task["dependencies"] == original["dependencies"], key)
    base = dossier_path(key)
    require(item["manifest"]["path"] == f"{base}/manifest.json", key)
    manifest = json.loads(pinned(root, item["manifest"], REVISION))
    require(manifest["task"] == key and manifest["state"] == "awaiting_review", key)
    files = audit.index_unique(manifest["files"], "path")
    raw = {
        name: pinned(root, {"path": f"{base}/{name}", "bytes": obj["size"],
                           "sha256": obj["sha256"]}, REVISION)
        for name, obj in files.items()
    }
    require(json.loads(raw["execution-state.json"])["state"] == "awaiting_review", key)
    findings = json.loads(raw["findings.json"])
    history = audit.index_unique(findings["historical_evidence"])
    symbols = findings["source_localizers"]
    require(findings["task"] == key and bool(findings["matrix"]) and bool(findings["pending"])
            and (len(files), len(history), len(symbols)) == POPULATIONS[short], key)
    for entry in history.values():
        require(entry["disposition"] == "preserved_evidence_not_rerun"
                and bool(entry["selector"]), key)
        path = historical_path(entry["path"])
        pinned(root, {**entry, "path": path, "revision": REVISION}, REVISION)
    for entry in symbols.values():
        raw_source = pinned(root, {**entry, "revision": entry["source_revision"],
                                   "sha256": entry["source_sha256"]})
        start, end = entry["lines"]
        chunk = b"".join(raw_source.splitlines(keepends=True)[start - 1:end])
        require(bool(chunk) and audit.digest(chunk) == entry["routine_sha256"], key)

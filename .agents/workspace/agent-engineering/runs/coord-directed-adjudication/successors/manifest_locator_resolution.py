"""Resuelve punteros explícitos sin ejecutar consumidores ni cambiar manifiestos."""

import hashlib
import json
from pathlib import PurePosixPath


def sha(raw):
    """Identifica bytes sin admitir una representación alterna."""
    return hashlib.sha256(raw).hexdigest()


def git_blob(raw):
    """Calcula el identificador Git del blob, no la identidad del artefacto."""
    return hashlib.sha1(f"blob {len(raw)}\0".encode() + raw).hexdigest()


def read_json(raw):
    """Rechaza propiedades duplicadas antes de construir un índice."""
    def unique(pairs):
        result = {}
        for key, value in pairs:
            if key in result:
                raise ValueError(f"Duplicate key: {key}")
            result[key] = value
        return result
    return json.loads(raw, object_pairs_hook=unique)


def canonical(value):
    """No permite rutas implícitas, normalización silenciosa ni fallback."""
    path = PurePosixPath(value)
    if (not path.parts or path.is_absolute() or str(path) != value or
            ".." in path.parts or ".git" in path.parts or "\\" in value or ":" in value):
        raise ValueError(f"Noncanonical path: {value}")
    return value


def verify_bytes(raw, expected):
    """Exige correspondencia de tamaño, SHA-256 y blob Git."""
    if (len(raw), sha(raw), git_blob(raw)) != (expected["size"], expected["sha256"], expected["git_blob"]):
        raise ValueError("Locator bytes differ from declared identity")


def resolve_locators(overlay_bytes, manifest_bytes, candidates, expected_keys):
    """Concilia una sola lectura de cada autoridad y separa presencia de permiso."""
    overlay, frozen = read_json(overlay_bytes), read_json(manifest_bytes)
    if len(expected_keys) != len(set(expected_keys)) or set(overlay) != set(expected_keys):
        raise ValueError("Unexpected locator population")
    manifest_digest = sha(manifest_bytes)
    results = []
    for key in expected_keys:
        row = overlay[key]
        group, _, index = row["historical_pointer"].split("/")
        if group != "" or not index.isdecimal() or str(int(index)) != index:
            raise ValueError("Invalid history locator")
        group = row["historical_pointer"].split("/")[1]
        if group not in ("artifacts", "dependencies") or int(index) >= len(frozen.get(group, ())):
            raise ValueError(f"Missing frozen locator: {key}")
        original = frozen[group][int(index)]
        active = row["active_candidate"]
        src = canonical(active["source"])
        target = canonical(active["proposed_destination"])
        if group == "artifacts":
            raw = json.dumps(original, sort_keys=True, separators=(",", ":")).encode()
            if (key != "artifact:" + index or original["path"] != src
                    or sha(raw) != row["historical_record_sha256"]
                    or (original["size"], original["sha256"]) !=
                    (active["original_identity"]["size"], active["original_identity"]["sha256"])):
                raise ValueError(f"Frozen artifact identity differs: {key}")
        elif (key != f"dependency:/dependencies/{index}" or src != original
              or row["historical_value"] != original or row["manifest_preimage_sha256"] != manifest_digest):
            raise ValueError(f"Frozen dependency identity differs: {key}")
        if target not in candidates:
            raise ValueError(f"Candidate not present: {target}")
        mode, payload = candidates[target]
        if mode != active["destination_mode"] or mode not in ("100644", "100755"):
            raise ValueError(f"Indirect candidate or inconsistent mode: {target}")
        verify_bytes(payload, active["destination_identity"])
        results.append({"key": key, "historical_pointer": row["historical_pointer"], "source": src,
                        "original_identity": active["original_identity"], "candidate": target,
                        "candidate_identity": active["destination_identity"], "present": True,
                        "execution_authorized": False, "disposition": row["disposition"]})
    return results

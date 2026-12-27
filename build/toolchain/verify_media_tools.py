"""Verifica el par multimedia Windows adjudicado, sin descarga ni ejecución."""

import argparse
import hashlib
import json
from pathlib import Path
import re
import sys
from urllib.parse import urlsplit

from verify_archive import require_archive, verify_archive


SCHEMA = "xpr_media_tools_v1"
TOOLS = ("ffmpeg.exe", "ffprobe.exe")
DIGEST = re.compile(r"[0-9a-f]{64}")


def unique_fields(pairs):
    """Rechaza campos JSON duplicados antes de interpretar el manifiesto."""
    fields = {}
    for key, value in pairs:
        if key in fields:
            raise ValueError("duplicate_media_manifest_field")
        fields[key] = value
    return fields


def verify_media_tools(manifest, expected, artifact_root):
    """Contrasta bytes con pines externos; no confiere activación."""
    require_archive(manifest)
    raw = manifest.read_bytes()
    actual = hashlib.sha256(raw).hexdigest()
    if DIGEST.fullmatch(expected) is None or actual != expected:
        raise ValueError("media_manifest_mismatch")
    record = json.loads(raw, object_pairs_hook=unique_fields)
    if (not isinstance(record, dict) or
            set(record) != {"schema", "platform", "version", "source_url", "sha256"} or
            record["schema"] != SCHEMA or record["platform"] != "windows-x64"):
        raise ValueError("invalid_media_manifest")
    version, source = record["version"], record["source_url"]
    if (not isinstance(version, str) or re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9.+_-]*", version) is None
            or not isinstance(source, str) or any(char.isspace() or ord(char) < 32 for char in source)):
        raise ValueError("invalid_media_provenance")
    url = urlsplit(source)
    if (url.scheme != "https" or not url.hostname or not url.path or
            url.username or url.password or url.query or url.fragment):
        raise ValueError("invalid_media_provenance")
    pins = record["sha256"]
    if (not isinstance(pins, dict) or set(pins) != set(TOOLS) or
            any(not isinstance(pin, str) or DIGEST.fullmatch(pin) is None for pin in pins.values())):
        raise ValueError("invalid_media_pair")
    for name in TOOLS:
        verify_archive(artifact_root / name, "sha256", pins[name])
    return {
        **record, "manifest_sha256": actual, "status": "VERIFIED_BYTES_ONLY",
        "media_execution": "NOT_RUN",
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", type=Path, required=True)
    parser.add_argument("--manifest-sha256", required=True)
    parser.add_argument("--artifact-root", type=Path, required=True)
    args = parser.parse_args()
    try:
        print(json.dumps(verify_media_tools(args.manifest, args.manifest_sha256,
                                           args.artifact_root), indent=2))
    except (OSError, ValueError) as exc:
        print(exc, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

"""Prepara en modo offline el par del ZIP propuesto para Windows x64."""

import argparse
from contextlib import ExitStack
import hashlib
import json
import os
from pathlib import Path
import stat
import sys
from zipfile import BadZipFile, ZipFile

from verify_archive import require_archive
from verify_media_tools import SCHEMA, TOOLS


PIN = Path(__file__).with_name("windows_media_release.json")


def file_identity(stream):
    """Permite detectar cambios entre la comprobación y la extracción."""
    info = os.fstat(stream.fileno())
    return info.st_size, info.st_mtime_ns, info.st_ctime_ns


def select_members(archive, prefix):
    """Selecciona exactamente los dos ejecutables bajo una raíz fija."""
    entries = archive.infolist()
    members = {}
    for name in TOOLS:
        expected = f"{prefix}/bin/{name}"
        matches = [entry for entry in entries if entry.filename.casefold() == expected.casefold()]
        if len(matches) != 1:
            raise ValueError(f"invalid_media_archive_member: {name}")
        member = matches[0]
        mode = stat.S_IFMT(member.external_attr >> 16)
        if (member.orig_filename != expected or member.filename != expected or member.is_dir() or
                mode not in (0, stat.S_IFREG) or not 0 < member.file_size <= 1024 ** 3):
            raise ValueError(f"invalid_media_archive_member: {name}")
        members[name] = member
    return members


def prepare_media_tools(archive_path, output, pin):
    """Comprueba el archivo completo antes de leer su tabla o crear el destino."""
    require_archive(archive_path)
    if archive_path.name != pin["archive_filename"]:
        raise ValueError("media_archive_name_mismatch")
    with ExitStack() as rollback:
        with archive_path.open("rb") as stream:
            identity = file_identity(stream)
            if identity[0] != pin["archive_size_bytes"]:
                raise ValueError("media_archive_size_mismatch")
            if hashlib.file_digest(stream, "sha256").hexdigest() != pin["archive_sha256"]:
                raise ValueError("media_archive_checksum_mismatch")
            stream.seek(0)
            with ZipFile(stream) as archive:
                members = select_members(archive, archive_path.stem)
                output.mkdir()
                rollback.callback(output.rmdir)
                binaries = output / "bin"
                binaries.mkdir()
                rollback.callback(binaries.rmdir)
                pins = {}
                for name, member in members.items():
                    digest = hashlib.sha256()
                    destination = binaries / name
                    with archive.open(member) as source, destination.open("xb") as target:
                        rollback.callback(destination.unlink)
                        for block in iter(lambda: source.read(1024 * 1024), b""):
                            target.write(block)
                            digest.update(block)
                    pins[name] = digest.hexdigest()
            if file_identity(stream) != identity:
                raise ValueError("media_archive_changed")
        manifest = {
            "schema": SCHEMA,
            "platform": "windows-x64",
            "version": pin["version"],
            "source_url": pin["source_url"],
            "sha256": pins,
        }
        raw = (json.dumps(manifest, indent=2) + "\n").encode("utf-8")
        manifest_path = output / "media-tools.json"
        with manifest_path.open("xb") as target:
            rollback.callback(manifest_path.unlink)
            target.write(raw)
        rollback.pop_all()
    return {
        "status": "PREPARED_PENDING_APPROVAL",
        "archive_sha256": pin["archive_sha256"],
        "manifest_sha256": hashlib.sha256(raw).hexdigest(),
        "media_execution": "NOT_RUN",
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    try:
        pin = json.loads(PIN.read_bytes())
        print(json.dumps(prepare_media_tools(args.archive, args.output, pin), indent=2))
    except (OSError, ValueError, BadZipFile) as exc:
        print(exc, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

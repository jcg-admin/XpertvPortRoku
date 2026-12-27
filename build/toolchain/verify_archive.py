"""Verifica archivos locales contra un manifiesto SHA; no descarga ni extrae."""

import argparse
from pathlib import Path
import re
import stat
import sys

from acquire_x02 import sha


def parse_manifest(path, algorithm):
    """Interpreta LF y CRLF sin normalizar los bytes de los archivos verificados."""
    text = path.read_bytes().decode("utf-8").replace("\r\n", "\n")
    digest_length = {"sha256": 64, "sha512": 128}[algorithm]
    pattern = re.compile(rf"([0-9a-fA-F]{{{digest_length}}}) [ *](.+)")
    records = {}
    names = set()
    for number, line in enumerate(text.removesuffix("\n").split("\n"), start=1):
        match = pattern.fullmatch(line)
        if not match:
            raise ValueError(f"invalid_manifest_record: line {number}")
        digest, name = match.groups()
        if (name != name.strip() or name.endswith(".") or
                any(char in '/\\:*?"<>|' or ord(char) < 32 for char in name)):
            raise ValueError(f"invalid_archive_name: line {number}")
        if name.casefold() in names:
            raise ValueError(f"duplicate_archive_name: line {number}")
        names.add(name.casefold())
        records[name] = digest.lower()
    return records


def require_archive(path):
    """Rechaza originales que no sean archivos regulares."""
    try:
        entry = path.lstat()
    except FileNotFoundError as exc:
        raise ValueError(f"archive_missing: {path.name}") from exc
    if (not stat.S_ISREG(entry.st_mode) or
            getattr(entry, "st_file_attributes", 0) & stat.FILE_ATTRIBUTE_REPARSE_POINT):
        raise ValueError(f"archive_not_regular: {path.name}")


def verify_archive(path, algorithm, digest):
    """Comprueba un archivo regular contra una huella ya interpretada."""
    require_archive(path)
    if sha(path, algorithm) != digest:
        raise ValueError(f"checksum_mismatch: {path.name}")


def verify_archives(manifest, root, algorithm):
    """Devuelve los nombres sólo si se verificaron todos los archivos."""
    records = parse_manifest(manifest, algorithm)
    for name, digest in records.items():
        verify_archive(root / name, algorithm, digest)
    return list(records)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("manifest", type=Path)
    parser.add_argument("--artifact-root", type=Path)
    parser.add_argument("--algorithm", choices=("sha256", "sha512"), default="sha512")
    args = parser.parse_args()
    try:
        for name in verify_archives(args.manifest, args.artifact_root or args.manifest.parent,
                                    args.algorithm):
            print(f"{name}: OK")
    except (OSError, ValueError) as exc:
        print(exc, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

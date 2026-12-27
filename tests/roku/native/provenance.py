"""Valida el ZIP y su comprobante Git antes de contactar al dispositivo."""
import hashlib
import io
import json
from pathlib import Path, PurePosixPath
import re
import stat
import subprocess
from zipfile import BadZipFile, ZipFile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
MAX_ARCHIVE = 16 * 1024 * 1024
MAX_EXPANDED = 48 * 1024 * 1024
LEGACY_ENTRY_POINT = "source/main.brs"
PACKAGE_ENTRY_POINTS = (LEGACY_ENTRY_POINT, "source/Main.brs")


class NativeError(Exception):
    """Comunica sólo códigos propios, nunca mensajes del dispositivo."""


def git(root, *args):
    result = subprocess.run(["git", "-C", str(root), *args], capture_output=True, timeout=10)
    if result.returncode:
        raise NativeError("git_provenance_unavailable")
    return result.stdout


def identify(path, version, root=ROOT):
    """Devuelve identidad comprobada y los mismos bytes que se instalarán."""
    records = json.loads((HERE / "packages.json").read_bytes())
    record = records.get(version)
    if record is None:
        raise NativeError("unregistered_version")
    try:
        entry_point = record.get("entry_point", LEGACY_ENTRY_POINT)
        if entry_point not in PACKAGE_ENTRY_POINTS:
            raise NativeError("invalid_archive_entry_point")
        with path.open("rb") as handle:
            raw = handle.read(MAX_ARCHIVE + 1)
        digest = hashlib.sha256(raw).hexdigest()
        if len(raw) > MAX_ARCHIVE or digest != record["sha256"]:
            raise NativeError("archive_sha256_mismatch")
        revision = record["revision"]
        receipt = record["receipt_revision"]
        if not all(re.fullmatch(r"[a-f0-9]{40}", value) for value in (revision, receipt)):
            raise NativeError("invalid_git_receipt")
        git(root, "merge-base", "--is-ancestor", revision, receipt)
        git(root, "merge-base", "--is-ancestor", receipt, "HEAD")
        proof = json.loads(git(root, "show", f"{receipt}:{record['proof_path']}"))
        if (proof["source_revision"] != revision or proof["candidate_sha256"] != digest
                or proof["candidate_bytes"] != len(raw)):
            raise NativeError("git_receipt_mismatch")
        with ZipFile(io.BytesIO(raw)) as book:
            found = {}
            expanded = 0
            for member in book.infolist():
                name = member.filename
                p = PurePosixPath(name)
                expanded += member.file_size
                if (name in found or p.is_absolute() or ".." in p.parts or "\\" in name
                        or member.flag_bits & 1 or member.is_dir()
                        or stat.S_ISLNK(member.external_attr >> 16) or expanded > MAX_EXPANDED):
                    raise NativeError("unexpected_archive_member")
                found[name] = hashlib.sha256(book.read(member)).hexdigest()
            entry_aliases = {name for name in found if name.casefold() == LEGACY_ENTRY_POINT}
            mandatory = {"manifest", entry_point, "components/MainScene.xml"}
            if (found != proof["files"] or not mandatory <= found.keys()
                    or entry_aliases != {entry_point}):
                raise NativeError("archive_inventory_mismatch")
            attrs = {}
            for line in book.read("manifest").decode("utf-8").splitlines():
                key, sep, value = line.partition("=")
                if sep and key in {"major_version", "minor_version", "build_version"}:
                    if key in attrs or not value.isascii() or not value.isdigit():
                        raise NativeError("invalid_manifest_version")
                    attrs[key] = str(int(value))
            actual = ".".join(attrs.get(k, "") for k in ("major_version", "minor_version", "build_version"))
            if actual != version:
                raise NativeError("manifest_version_mismatch")
        return {"name": record["name"], "sha256": digest, "version": version, "revision": revision,
                "receipt_revision": receipt, "entries": len(found)}, raw
    except (OSError, BadZipFile, UnicodeError, KeyError, ValueError, subprocess.TimeoutExpired):
        raise NativeError("cannot_verify_archive") from None

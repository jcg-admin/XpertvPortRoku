"""Valida estructura e identidad acotadas de ZIP embebidos, sólo en memoria."""

from hashlib import sha256
from io import BytesIO
from pathlib import PurePosixPath
import re
import stat
import zlib
from zipfile import BadZipFile, ZIP_DEFLATED, ZIP_STORED, ZipFile

from embedded_library import LIBRARY_MEMBER, LIBRARY_URI, plan_embedded_library
from library_provider import MANIFEST_PATH, ROOT_PATH, inspect_provider
from prepare_sources import APP_BOOTSTRAP_PAIR, APP_MEMBERS, OWNED_OMIT, admitted, remember_portable_member
from build_candidate import roku_version_text


MAX_ARCHIVE_BYTES = 16 * 1024 * 1024
MAX_MEMBER_BYTES = 16 * 1024 * 1024
MAX_EXPANDED_BYTES = 32 * 1024 * 1024
MAX_MEMBERS = 1024
CHUNK_BYTES = 64 * 1024

HOST_MEMBERS = APP_MEMBERS | APP_BOOTSTRAP_PAIR
NESTED_ROOT = "components/LibraryRoot.xml"
NESTED_REQUIRED = {"manifest", NESTED_ROOT, "components/MainScene.brs"}
NESTED_BLOCKED = OWNED_OMIT | {"source/Main.brs", "components/MainScene.xml"} | APP_BOOTSTRAP_PAIR


def scan_members(archive):
    """Rechaza miembros no portables, repetidos, no regulares o fuera de límites."""
    entries = archive.infolist()
    if len(entries) > MAX_MEMBERS or sum(item.file_size for item in entries) > MAX_EXPANDED_BYTES:
        raise ValueError("Embedded archive exceeds inventory limits")
    members, identities = {}, {}
    for item in entries:
        name = item.filename
        path = PurePosixPath(name)
        if (name != item.orig_filename or not name or path.is_absolute()
                or name != path.as_posix() or any(part in (".", "..") for part in path.parts)
                or len(name) > 240 or name in members or item.is_dir()
                or any(re.fullmatch(r"(?:con|prn|aux|nul|com[1-9]|lpt[1-9])(?:\..*)?", part, re.I)
                       for part in path.parts)
                or stat.S_IFMT(item.external_attr >> 16) not in (0, stat.S_IFREG)
                or item.flag_bits & 1 or item.compress_type not in (ZIP_STORED, ZIP_DEFLATED)
                or item.file_size > MAX_MEMBER_BYTES):
            raise ValueError("Unsafe, duplicate or oversized embedded archive member")
        remember_portable_member(name, identities)
        members[name] = item
    return members


def verify_crc(archive, members):
    """Lee en fragmentos y comprueba CRC sin extraer ni generar archivos."""
    for entry in members.values():
        seen = 0
        with archive.open(entry) as stream:
            while block := stream.read(CHUNK_BYTES):
                seen += len(block)
                if seen > entry.file_size:
                    raise ValueError("Embedded archive member exceeds its declared size")
        if seen != entry.file_size:
            raise ValueError("Embedded archive member size differs")


def inspect_embedded_archives(outer_bytes, receipt, *, expected_revision, expected_version,
                              expected_sha256, expected_provider_files):
    """Inspecciona un ZIP exterior y un único ZIP interior, sin otorgar autoridad."""
    if not isinstance(outer_bytes, bytes) or not 0 < len(outer_bytes) <= MAX_ARCHIVE_BYTES:
        raise ValueError("Invalid or oversized outer embedded archive")
    try:
        with ZipFile(BytesIO(outer_bytes)) as outer:
            app = scan_members(outer)
            if app.keys() != HOST_MEMBERS | {LIBRARY_MEMBER}:
                raise ValueError("Expected exact app members and one embedded-library slot")
            plan = plan_embedded_library(
                outer.read(app[LIBRARY_MEMBER]), receipt,
                expected_revision=expected_revision, expected_version=expected_version,
                expected_sha256=expected_sha256, app_members=HOST_MEMBERS,
            )
            if len(plan.payload) > MAX_ARCHIVE_BYTES:
                raise ValueError("Oversized nested library archive")
            if roku_version_text(outer.read(app["manifest"]).decode("utf-8")) != expected_version:
                raise ValueError("Outer app version differs from expected release")
            with ZipFile(BytesIO(plan.payload)) as nested:
                library = scan_members(nested)
                if (not NESTED_REQUIRED <= library.keys()
                        or any(not admitted(name) or name in NESTED_BLOCKED for name in library)):
                    raise ValueError("Missing or unexpected nested library member")
                manifest = nested.read(library["manifest"])
                root = nested.read(library[NESTED_ROOT])
                names = {MANIFEST_PATH: sha256(manifest).hexdigest(), ROOT_PATH: sha256(root).hexdigest()}
                if names != expected_provider_files:
                    raise ValueError("Nested provider files differ from expected identity")
                if roku_version_text(manifest.decode("utf-8")) != expected_version:
                    raise ValueError("Nested library version differs from expected release")
                provider = inspect_provider(manifest, root)
                verify_crc(nested, library)
            verify_crc(outer, {name: entry for name, entry in app.items() if name != LIBRARY_MEMBER})
    except (BadZipFile, RuntimeError, EOFError, NotImplementedError, zlib.error) as error:
        raise ValueError("Invalid embedded ZIP structure or member data") from error
    return dict(
        scope="roku_embedded_archive_structure",
        source_revision=expected_revision, version=expected_version, embedded_slot=LIBRARY_URI,
        outer_sha256=sha256(outer_bytes).hexdigest(), nested_library_sha256=expected_sha256,
        provider=provider, outer_members=len(app), nested_members=len(library),
        authorization="NOT_CONFERRED", runtime="NOT_RUN",
    )

"""Valida estructura e identidad acotadas de ZIP embebidos, sólo en memoria."""

from collections.abc import Mapping
from hashlib import sha256
from io import BytesIO
from pathlib import PurePosixPath
import re
import stat
import zlib
from zipfile import BadZipFile, ZIP_DEFLATED, ZIP_STORED, ZipFile

from embedded_library import LIBRARY_MEMBER, LIBRARY_URI, plan_embedded_library
from library_provider import MANIFEST_PATH, ROOT_PATH, inspect_provider
from prepare_sources import (APP_BOOTSTRAP_PAIR, APP_MEMBERS, OWNED_OMIT, admitted, remember_portable_member,
                            SCENE_XML_ALIASES, SCENE_SCRIPT_ALIASES, scene_member)
from build_candidate import roku_version_text


MAX_ARCHIVE_BYTES = 16 * 1024 * 1024
MAX_MEMBER_BYTES = 16 * 1024 * 1024
MAX_EXPANDED_BYTES = 32 * 1024 * 1024
MAX_MEMBERS = 1024
CHUNK_BYTES = 64 * 1024

HOST_MEMBERS = APP_MEMBERS | APP_BOOTSTRAP_PAIR
NESTED_ROOT = "components/LibraryRoot.xml"
NESTED_REQUIRED = {"manifest", NESTED_ROOT, "components/MainScene.brs"}
NESTED_BLOCKED = OWNED_OMIT | {"source/Main.brs", *SCENE_XML_ALIASES} | APP_BOOTSTRAP_PAIR


def require_nested_members(members):
    """Exige inventario y un único script del ciclo de vida en ambos layouts."""
    if (not (NESTED_REQUIRED - set(SCENE_SCRIPT_ALIASES)) <= members.keys()
            or any(not admitted(name) or name in NESTED_BLOCKED for name in members)):
        raise ValueError("Missing or unexpected nested library member")
    scene_member(members, SCENE_SCRIPT_ALIASES)
    blocked = {name.casefold() for name in SCENE_XML_ALIASES}
    if any(name.casefold() in blocked for name in members):
        raise ValueError("Unexpected nested MainScene wrapper")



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


def check_inventory(members, expected):
    """Comprueba rutas y tamaños autorizados sin leer todavía el contenido."""
    if not isinstance(expected, Mapping) or members.keys() != expected.keys():
        raise ValueError("Embedded archive inventory paths differ")
    for name, entry in members.items():
        record = expected[name]
        if (not isinstance(record, dict) or record.keys() != {"bytes", "sha256"}
                or type(record["bytes"]) is not int or record["bytes"] != entry.file_size):
            raise ValueError("Embedded archive inventory size or record differs")
        if not isinstance(record["sha256"], str) or not re.fullmatch(r"[a-f0-9]{64}", record["sha256"]):
            raise ValueError("Invalid expected embedded archive inventory digest")


def verify_member(archive, entry, expected_sha256):
    """Coteja CRC, longitud y SHA-256 por fragmentos sin extraer archivos."""
    digest = sha256()
    seen = 0
    with archive.open(entry) as stream:
        while block := stream.read(CHUNK_BYTES):
            seen += len(block)
            if seen > entry.file_size:
                raise ValueError("Embedded archive member exceeds its declared size")
            digest.update(block)
    if seen != entry.file_size:
        raise ValueError("Embedded archive member size differs")
    if digest.hexdigest() != expected_sha256:
        raise ValueError("Embedded archive inventory digest differs")


def inspect_inner_library(library_bytes, *, expected_version, expected_provider_files,
                          expected_library_inventory):
    """Coteja una biblioteca en memoria, sin requerir anfitrión ni otorgar autoridad."""
    if not isinstance(library_bytes, bytes) or not 0 < len(library_bytes) <= MAX_ARCHIVE_BYTES:
        raise ValueError("Invalid or oversized nested library archive")
    try:
        with ZipFile(BytesIO(library_bytes)) as nested:
            library = scan_members(nested)
            require_nested_members(library)
            check_inventory(library, expected_library_inventory)
            manifest = nested.read(library["manifest"])
            root = nested.read(library[NESTED_ROOT])
            names = {MANIFEST_PATH: sha256(manifest).hexdigest(), ROOT_PATH: sha256(root).hexdigest()}
            if names != expected_provider_files:
                raise ValueError("Nested provider files differ from expected identity")
            if roku_version_text(manifest.decode("utf-8")) != expected_version:
                raise ValueError("Nested library version differs from expected release")
            provider = inspect_provider(manifest, root)
            for name, entry in library.items():
                verify_member(nested, entry, expected_library_inventory[name]["sha256"])
    except (BadZipFile, RuntimeError, EOFError, NotImplementedError, zlib.error) as error:
        raise ValueError("Invalid embedded ZIP structure or member data") from error
    return dict(
        scope="roku_inner_archive_structure", version=expected_version,
        library_sha256=sha256(library_bytes).hexdigest(), library_bytes=len(library_bytes),
        provider=provider, members=len(library), authorization="NOT_CONFERRED", runtime="NOT_RUN",
    )


def inspect_embedded_archives(outer_bytes, receipt, *, expected_revision, expected_version,
                              expected_sha256, expected_provider_files,
                              expected_app_inventory, expected_library_inventory):
    """Coteja los dos ZIP con inventarios esperados, sin otorgar autoridad.

    La receta llamante debe obtener los inventarios de una fuente independiente.
    Este control no autentica al llamante ni concede permiso de distribución.
    """
    if not isinstance(outer_bytes, bytes) or not 0 < len(outer_bytes) <= MAX_ARCHIVE_BYTES:
        raise ValueError("Invalid or oversized outer embedded archive")
    try:
        with ZipFile(BytesIO(outer_bytes)) as outer:
            app = scan_members(outer)
            if app.keys() != HOST_MEMBERS | {LIBRARY_MEMBER}:
                raise ValueError("Expected exact app members and one embedded-library slot")
            check_inventory(app, expected_app_inventory)
            if expected_app_inventory[LIBRARY_MEMBER]["sha256"] != expected_sha256:
                raise ValueError("Embedded slot inventory digest differs from pinned library")
            plan = plan_embedded_library(
                outer.read(app[LIBRARY_MEMBER]), receipt,
                expected_revision=expected_revision, expected_version=expected_version,
                expected_sha256=expected_sha256, app_members=HOST_MEMBERS,
            )
            if roku_version_text(outer.read(app["manifest"]).decode("utf-8")) != expected_version:
                raise ValueError("Outer app version differs from expected release")
            library = inspect_inner_library(
                plan.payload, expected_version=expected_version,
                expected_provider_files=expected_provider_files,
                expected_library_inventory=expected_library_inventory,
            )
            for name, entry in app.items():
                if name != LIBRARY_MEMBER:
                    verify_member(outer, entry, expected_app_inventory[name]["sha256"])
    except (BadZipFile, RuntimeError, EOFError, NotImplementedError, zlib.error) as error:
        raise ValueError("Invalid embedded ZIP structure or member data") from error
    return dict(
        scope="roku_embedded_archive_structure",
        source_revision=expected_revision, version=expected_version, embedded_slot=LIBRARY_URI,
        outer_sha256=sha256(outer_bytes).hexdigest(), nested_library_sha256=expected_sha256,
        provider=library["provider"], outer_members=len(app), nested_members=library["members"],
        authorization="NOT_CONFERRED", runtime="NOT_RUN",
    )

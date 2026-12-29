"""Simula dos etapas ZIP en memoria y devuelve sólo el resumen estructural."""

from io import BytesIO
import sys
from zipfile import ZIP_STORED, ZipFile

from embedded_archive_guard import (
    HOST_MEMBERS, MAX_ARCHIVE_BYTES, MAX_MEMBER_BYTES, MAX_MEMBERS, inspect_embedded_archives,
)
from embedded_library import plan_embedded_library
from prepare_sources import ROOT


sys.path.insert(0, str(ROOT / ".agents/tools"))
from packages import write_canonical_members  # noqa: E402


def _serialize_members(members):
    """Usa el mismo serializador canónico sin abrir un destino de disco."""
    if (len(members) > MAX_MEMBERS
            or any(not isinstance(data, bytes) or len(data) > MAX_MEMBER_BYTES for data in members.values())
            or sum(map(len, members.values())) > MAX_ARCHIVE_BYTES):
        raise ValueError("Embedded ZIP simulation input exceeds its limits")
    target = BytesIO()
    with ZipFile(target, "w", compression=ZIP_STORED) as archive:
        write_canonical_members(archive, members.items())
    content = target.getvalue()
    if len(content) > MAX_ARCHIVE_BYTES:
        raise ValueError("Embedded ZIP simulation output exceeds its limits")
    return content


def simulate_embedded_zip(app_members, library_members, receipt, *, expected_revision,
                          expected_version, expected_sha256, expected_provider_files,
                          expected_app_inventory, expected_library_inventory):
    """Prueba el orden biblioteca→app sin devolver bytes ni habilitar un distribuidor."""
    if app_members.keys() != HOST_MEMBERS:
        raise ValueError("Expected exact host inputs before adding the embedded slot")
    nested = _serialize_members(library_members)
    slot = plan_embedded_library(
        nested, receipt, expected_revision=expected_revision, expected_version=expected_version,
        expected_sha256=expected_sha256, app_members=app_members,
    )
    app = _serialize_members({**app_members, slot.member: slot.payload})
    proof = inspect_embedded_archives(
        app, receipt, expected_revision=expected_revision, expected_version=expected_version,
        expected_sha256=expected_sha256, expected_provider_files=expected_provider_files,
        expected_app_inventory=expected_app_inventory, expected_library_inventory=expected_library_inventory,
    )
    return {**proof, "scope": "roku_embedded_zip_simulation", "package_generated": False}

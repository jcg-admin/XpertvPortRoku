"""Modela únicamente el traspaso local de la biblioteca embebida Roku."""

from dataclasses import dataclass
from hashlib import sha256
import re
from typing import Iterable, Mapping


LIBRARY_MEMBER = "lib/xupertv-lib.zip"
LIBRARY_URI = "pkg:/" + LIBRARY_MEMBER
LIBRARY_ROLE = "xupertv-lib"
VERSION = re.compile(r"(?:0|[1-9][0-9]{0,8})(?:\.(?:0|[1-9][0-9]{0,8})){2}")


@dataclass(frozen=True)
class EmbeddedLibraryPlan:
    """Conserva los bytes verificados para el único destino de integración."""

    member: str
    uri: str
    payload: bytes


def plan_embedded_library(
    payload: bytes,
    receipt: Mapping[str, str],
    *,
    expected_revision: str,
    expected_version: str,
    expected_sha256: str,
    app_members: Iterable[str],
) -> EmbeddedLibraryPlan:
    """Verifica identidad solicitada; no interpreta ZIP ni concede admisión."""
    if (not re.fullmatch(r"[a-f0-9]{40}", expected_revision) or expected_revision == "0" * 40
            or not VERSION.fullmatch(expected_version)
            or not re.fullmatch(r"[a-f0-9]{64}", expected_sha256)):
        raise ValueError("Invalid expected embedded library identity")
    identity = dict(role=LIBRARY_ROLE, revision=expected_revision, version=expected_version,
                    sha256=expected_sha256)
    if receipt != identity:
        raise ValueError("Embedded library receipt identity differs")
    if not isinstance(payload, bytes) or not payload or sha256(payload).hexdigest() != expected_sha256:
        raise ValueError("Missing or corrupt embedded library bytes")

    for member in app_members:
        parts = member.split("/")
        if (not member or any(not part or part in (".", "..") or part.endswith((".", " "))
                              or any(ord(char) < 32 or char in '\\:*?"<>|' for char in part)
                              for part in parts)):
            raise ValueError("Invalid app member path")
        folded = member.casefold()
        if (folded == "lib" or (parts[0].casefold() == "lib" and parts[0] != "lib")
                or folded == LIBRARY_MEMBER or folded.startswith(LIBRARY_MEMBER + "/")):
            raise ValueError("App already occupies the embedded library destination")
    return EmbeddedLibraryPlan(LIBRARY_MEMBER, LIBRARY_URI, payload)

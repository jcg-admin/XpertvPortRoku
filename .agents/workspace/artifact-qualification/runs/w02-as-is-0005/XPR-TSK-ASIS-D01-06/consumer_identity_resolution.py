"""Resuelve identidades de migración sobre un inventario inmutable."""
from pathlib import PurePosixPath


def resolve_identity(source, forward, inventory, expected):
    """Valida destino único, ruta relativa e identidad exacta."""
    if source not in forward:
        raise ValueError("unknown_source")
    destination = forward[source]
    path = PurePosixPath(destination)
    if path.is_absolute() or ".." in path.parts or destination == source:
        raise ValueError("obsolete_or_unsafe_path")
    if len(set(forward.values())) != len(forward):
        raise ValueError("collision")
    if destination not in inventory:
        raise ValueError("missing_destination")
    if inventory[destination] != expected:
        raise ValueError("identity_mismatch")
    return destination


def locate_root(script, markers):
    """Encuentra la raíz de una topología sintética con marcador Git."""
    for parent in PurePosixPath(script).parents:
        if str(parent) in markers:
            return str(parent)
    raise ValueError("missing_root")

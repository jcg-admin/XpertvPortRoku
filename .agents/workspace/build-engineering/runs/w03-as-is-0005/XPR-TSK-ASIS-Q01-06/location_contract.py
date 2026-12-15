"""Contratos de localización sin autoridad ni ejecución de consumidores."""
from hashlib import sha256
from pathlib import Path, PurePosixPath


def explicit_repository_root(value):
    """Exige una raíz explícita con marcadores del repositorio."""
    if not value:
        raise ValueError('repository_root_required')
    root = Path(value)
    if not root.is_absolute() or not root.is_dir():
        raise ValueError('repository_root_invalid')
    root = root.resolve()
    if not (root / 'uv.lock').is_file() or not (root / 'build').is_dir():
        raise ValueError('repository_root_markers_missing')
    return root


def relative_location(relative):
    """Rechaza localizadores no canónicos antes de cualquier lectura."""
    name = PurePosixPath(relative)
    if (name.is_absolute() or '..' in name.parts or not name.parts
            or str(name) != relative or '\\' in relative):
        raise ValueError('relative_location_invalid')
    return name


def verified_bytes(root, relative, expected):
    """Lee una ruta exacta, sin fallback, y verifica los bytes leídos."""
    name = relative_location(relative)
    root = Path(root).resolve()
    target = root.joinpath(*name.parts)
    if not target.resolve().is_relative_to(root):
        raise ValueError('location_outside_root')
    if any(root.joinpath(*name.parts[:index]).is_symlink()
           for index in range(1, len(name.parts) + 1)):
        raise ValueError('location_symlink')
    if not target.is_file():
        raise ValueError('destination_missing')
    payload = target.read_bytes()
    if sha256(payload).hexdigest() != expected:
        raise ValueError('identity_mismatch')
    return payload


def relocation_index(records):
    """Construye una relación biyectiva, sin destinos compartidos."""
    sources = {}
    destinations = set()
    for record in records:
        source = record['source']
        destination = record['destination']
        relative_location(source)
        relative_location(destination)
        if source in sources or destination in destinations:
            raise ValueError('location_collision')
        if source == destination:
            raise ValueError('location_not_migrated')
        sources[source] = record
        destinations.add(destination)
    return sources


def resolve_relocated_bytes(root, records, source):
    """Resuelve sólo el mapa explícito y no usa la ubicación obsoleta."""
    index = relocation_index(records)
    if source not in index:
        raise ValueError('historical_location_unmapped')
    record = index[source]
    stale = Path(root) / source
    if stale.exists() or stale.is_symlink():
        raise ValueError('historical_and_candidate_collision')
    return verified_bytes(root, record['destination'], record['sha256'])


def select_import_bytes(root, relative, expected, candidates):
    """Rechaza selección ambigua; devuelve bytes sin importar el módulo."""
    target = Path(root).resolve() / relative
    choices = {Path(candidate).resolve() for candidate in candidates}
    if choices != {target.resolve()}:
        raise ValueError('ambiguous_or_wrong_module_location')
    return verified_bytes(root, relative, expected)

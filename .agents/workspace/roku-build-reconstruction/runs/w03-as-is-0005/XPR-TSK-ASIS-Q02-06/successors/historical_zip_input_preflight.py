"""Verifica insumos del arnés ZIP sin importarlo ni construir."""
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


def qualify_historical_inputs(source, manifest, revision, profile, expected):
    """Comprueba raíces e identidades, sin imports ni construcción."""
    source = explicit_repository_root(source)
    manifest = Path(manifest) if manifest else None
    if not manifest or not manifest.is_absolute() or not manifest.is_dir():
        raise ValueError('manifest_root_required')
    if revision != expected['revision'] or profile not in expected['profiles']:
        raise ValueError('historical_revision_or_profile_mismatch')
    for name, identity in expected['source_identities'].items():
        verified_bytes(source, name, identity)
    for name, identity in expected['profiles'][profile].items():
        verified_bytes(manifest, name, identity)
    return {'source_root': str(source),
            'manifest_root': str(manifest.resolve()),
            'revision': revision, 'profile': profile,
            'packages_location': str(source / 'research/packages.py'),
            'authority': 'identity_only_not_execution'}

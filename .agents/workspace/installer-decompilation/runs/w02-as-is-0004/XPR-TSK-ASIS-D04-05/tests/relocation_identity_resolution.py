"""Verificar rutas de migración sin ejecutar consumidores históricos."""


def resolve_relocation(source, relocation_map, expected_digest, observed):
    """Resolver sólo cuando existe un destino único y su hash coincide."""
    target = relocation_map.get(source)
    if target is None:
        raise ValueError('unknown source')
    if list(relocation_map.values()).count(target) != 1:
        raise ValueError('target collision')
    if source in observed:
        raise ValueError('stale source path')
    if target not in observed:
        raise ValueError('missing target')
    if observed[target] != expected_digest:
        raise ValueError('target digest mismatch')
    return target

"""Adaptador experimental, sin integración ni concesión de autoridad."""
import hashlib
import json


def normalize_legacy(raw, expected_sha256):
    """Solo migra un fixture histórico explícitamente identificado."""
    if hashlib.sha256(raw).hexdigest() != expected_sha256:
        raise ValueError('Identidad histórica incorrecta')

    def unique(pairs):
        result = {}
        for key, value in pairs:
            if key in result:
                raise ValueError('Clave duplicada')
            result[key] = value
        return result

    plan = json.loads(raw, object_pairs_hook=unique)
    entries = plan['entries']
    lots = plan['lots']
    names = [row['file'] for row in entries]
    if (type(plan['required_unique']) is not int
            or len(names) != plan['required_unique']
            or len(names) != len(set(names))):
        raise ValueError('Inventario inconsistente')
    if (any('lots' in row for row in entries)
            or any('count' in group for group in lots.values())):
        raise ValueError('Esquema mixto o extendido no migrable')
    memberships = {name: [] for name in names}
    for lot, group in lots.items():
        files = group['files']
        if (not isinstance(files, list) or len(files) != len(set(files))
                or not set(files) <= memberships.keys()):
            raise ValueError('Pertenencia inconsistente')
        group['count'] = len(files)
        for name in files:
            memberships[name].append(lot)
    for row in entries:
        declared = memberships[row['file']]
        if not declared:
            raise ValueError('Entrada sin lote')
        row['lots'] = sorted(declared)
    return plan

"""Oráculos experimentales; no son autoridad ni activan consumidores."""
import hashlib
import re
import xml.etree.ElementTree as ET

PERMISSIONS = ('internal_use', 'redistribution', 'host',
               'normal_installation', 'activation')
REQUIRED = {
    'internal_use': {'internal_use'},
    'redistribution': {'internal_use', 'redistribution'},
    'host': {'internal_use', 'host'},
    'normal_installation': {'internal_use', 'host', 'normal_installation'},
    'activation': {'internal_use', 'host', 'activation'},
}
BINDINGS = {'lot', 'profile', 'dest', 'receipt_sha256', 'lock_sha256',
            'tree_sha256'}


def digest(raw):
    return hashlib.sha256(raw).hexdigest()


def valid_sha(value):
    return isinstance(value, str) and re.fullmatch('[0-9a-f]{64}', value)


def proposed_gate(document, operation, observed):
    """Propuesta estricta de composición, antes de cualquier consumidor."""
    decisions = document.get('decisions')
    if not isinstance(decisions, dict) or set(decisions) != set(PERMISSIONS):
        raise ValueError('Decisiones incompletas o de tipo incorrecto')
    if any(type(v) is not str or v not in ('approved', 'pending', 'denied')
           for v in decisions.values()):
        raise ValueError('Estado de decisión no reconocido')
    legacy = document.get('requested_decisions', decisions)
    if legacy != decisions:
        raise ValueError('Campos de decisión contradictorios')
    if operation not in REQUIRED or any(
            decisions[k] != 'approved' for k in REQUIRED[operation]):
        raise ValueError('Permiso específico no aprobado')
    bindings = document.get('bindings')
    if (not isinstance(bindings, dict) or set(bindings) != BINDINGS
            or not isinstance(observed, dict) or set(observed) != BINDINGS):
        raise ValueError('Vinculaciones incompletas')
    for key in BINDINGS:
        if (not isinstance(bindings[key], str) or not bindings[key]
                or (key.endswith('_sha256') and not valid_sha(bindings[key]))
                or bindings[key] != observed[key]):
            raise ValueError('Vinculación no válida: ' + key)
    return True


def validate_membership(plan):
    """Alternativa de consistencia bidireccional, no cambio productivo."""
    entries = {r['file']: r for r in plan['entries']}
    if len(entries) != len(plan['entries']) or len(entries) != plan['required_unique']:
        raise ValueError('Inventario inconsistente')
    memberships = {name: set() for name in entries}
    for lot, group in plan['lots'].items():
        files = group['files']
        if len(files) != len(set(files)) or group['count'] != len(files):
            raise ValueError('Conteo o pertenencia inconsistente')
        for name in files:
            if name not in memberships:
                raise ValueError('Miembro desconocido')
            memberships[name].add(lot)
    for name, row in entries.items():
        if (not memberships[name] or len(row['lots']) != len(set(row['lots']))
                or memberships[name] != set(row['lots'])):
            raise ValueError('Pertenencia bidireccional inconsistente')
    return True


def verify_render(source, outputs, record):
    """Comprueba identidad y SVG; no demuestra procedencia del motor."""
    if digest(source) != record['source_sha256']:
        raise ValueError('Fuente alterada')
    if len(outputs) != 2 or any(raw is None for raw in outputs):
        raise ValueError('Salida faltante')
    if any(digest(raw) != record['svg_sha256'] for raw in outputs):
        raise ValueError('Salida obsoleta o no reproducible')
    for raw in outputs:
        if b'<!DOCTYPE' in raw.upper() or b'<!ENTITY' in raw.upper():
            raise ValueError('Declaración XML no permitida')
        if ET.fromstring(raw).tag != '{http://www.w3.org/2000/svg}svg':
            raise ValueError('No es SVG')
    return True

"""Controles candidatos aislados; nunca conceden permisos ni ejecutan consumidores."""
import hashlib
import json
from pathlib import Path, PurePosixPath
import re

PERMISSIONS = ('internal_use', 'redistribution', 'host',
               'normal_installation', 'activation')


def digest(raw):
    return hashlib.sha256(raw).hexdigest()


def unique(items, key):
    result = {}
    for item in items:
        identity = item[key]
        if identity in result:
            raise ValueError('Identidad duplicada: ' + identity)
        result[identity] = item
    return result


def unique_pairs(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError('Clave JSON duplicada: ' + key)
        result[key] = value
    return result


def load_document(raw, external_sha256):
    if digest(raw) != external_sha256:
        raise ValueError('Digest externo distinto')
    data = json.loads(raw, object_pairs_hook=unique_pairs)
    if not isinstance(data, dict):
        raise ValueError('Documento no es objeto')
    return data


def require_scope(data, operation, expected):
    """Modelo de precondición propuesto; no es una autoridad de Dirección."""
    if operation not in ('normal_installation', 'activation', 'redistribution'):
        raise ValueError('Operación desconocida')
    decisions = data.get('decisions', {})
    if set(decisions) != set(PERMISSIONS):
        raise ValueError('Decisiones incompletas')
    required = {'internal_use', operation}
    if operation in ('normal_installation', 'activation'):
        required.add('host')
    if any(decisions[k] != 'approved' for k in required):
        raise ValueError('Permiso específico pendiente')
    bindings = data.get('bindings')
    if not isinstance(bindings, dict) or bindings != expected:
        raise ValueError('Identidad de ámbito distinta')
    # No se infiere activación de instalación o viceversa; se comprueba el
    # contrato particular y su evidencia funcional por separado.
    return True


def reconcile(plan, npm, dotnet):
    entries = unique(plan['entries'], 'file')
    if len(entries) != plan['required_unique']:
        raise ValueError('Población distinta')
    union = set()
    for lot, group in plan['lots'].items():
        files = group['files']
        if len(files) != len(set(files)) or not set(files) <= entries.keys():
            raise ValueError('Lote inconsistente: ' + lot)
        union.update(files)
        for name in files:
            if lot not in entries[name]['lots']:
                raise ValueError('Pertenencia distinta: ' + name)
    if union != entries.keys() or any(set(row['lots']) != {
            lot for lot, group in plan['lots'].items() if name in group['files']}
            for name, row in entries.items()):
        raise ValueError('Cobertura de lotes distinta')
    available = unique(npm['packages'], 'payload_path')
    if len(available) != npm['total']:
        raise ValueError('Cobertura npm distinta')
    for path, row in available.items():
        expected = entries[path]
        if (expected['kind'] != 'npm' or row['sha512'] != expected['hashes']['sha512']
                or row['url'] != expected['url'] or set(row['lots']) != set(expected['lots'])
                or not re.fullmatch('[0-9a-f]{64}', row['observed_sha256'])):
            raise ValueError('Recibo npm distinto: ' + path)
    binaries = unique(dotnet['entries'], 'file')
    if len(binaries) != dotnet['verified'] or len(binaries) != dotnet['required']:
        raise ValueError('Recibo .NET incompleto')
    for path, row in binaries.items():
        if (path in available or entries[path]['lots'] != ['dotnet_and_net48']
                or row['status'] != 'verified_bytes_only'
                or row['sha256'] != entries[path]['hashes']['sha256']):
            raise ValueError('Recibo .NET distinto: ' + path)
    return entries, set(available) | set(binaries)


def trace_notices(inventory, receipt, followup, decisions, proposals):
    records = unique(inventory['records'], 'payload_path')
    originals = unique(receipt['packages'], 'payload_path')
    pending = unique(followup['records'], 'path')
    expected_pending = set().union(*(set(x['pending_notices'])
                                    for x in decisions['proposals'].values()))
    if records.keys() != originals.keys() or set(pending) != expected_pending:
        raise ValueError('Cobertura de avisos distinta')
    result = []
    for path, record in sorted(records.items()):
        original = originals[path]
        if (record['name'], record['version'], record['sha256']) != (
                original['name'], original['version'], original['observed_sha256']):
            raise ValueError('Identidad de aviso distinta: ' + path)
        for lot in original['lots']:
            proposal = proposals[lot]['entries'][path]
            if proposal['sha256'] != record['sha256'] or proposal['license'] != record['declared_license']:
                raise ValueError('Propuesta de licencia distinta: ' + path)
            if proposal['disposition'] != 'pending_direction_review':
                raise ValueError('No se admite autorización por metadatos')
        names = record['notice_candidates']
        if len(names) != len(set(names)) or any(not n.startswith('package/') or
                '..' in PurePosixPath(n).parts for n in names):
            raise ValueError('Referencia no específica del paquete')
        if path in pending:
            row = pending[path]
            if (row['name'], row['version'], row['tar_sha256'], row['license']) != (
                    record['name'], record['version'], record['sha256'], record['declared_license']):
                raise ValueError('Seguimiento de aviso distinto: ' + path)
            if row['exact_notice_recovered'] or names:
                raise ValueError('Evidencia de aviso pendiente inconsistente')
            state = 'pending_exact_notice'
        elif names:
            if any(proposals[lot]['entries'][path]['notice_reference'] != names
                   for lot in original['lots']):
                raise ValueError('Referencia de aviso no coincide con propuesta')
            state = 'named_candidate_only'
        else:
            # Los dos casos de README se reconocen únicamente por la
            # adjudicación histórica y la referencia exacta de propuesta.
            if (record['name'], record['version']) not in (('errno', '0.1.8'), ('isarray', '1.0.0')):
                raise ValueError('Aviso sin disposición')
            references = [proposals[lot]['entries'][path] for lot in original['lots']]
            if not all(x['notice_reference'] == ['package/README.md'] and x['notice_status'] != 'pending_exact_notice'
                       for x in references):
                raise ValueError('Falta referencia README')
            state = 'readme_text_previously_accepted'
        result.append({'path': path, 'name': record['name'], 'version': record['version'],
                       'sha256': record['sha256'], 'lots': original['lots'],
                       'license': record['declared_license'], 'state': state,
                       'notice_candidates': names,
                       'proposal_references': {lot: proposals[lot]['entries'][path]['notice_reference']
                                               for lot in original['lots']},
                       'use_authorization': 'pending', 'redistribution': 'pending'})
    return result


def verify_manifest(root, rows):
    expected = unique(rows, 'path')
    observed = {p.relative_to(root).as_posix(): p for p in root.rglob('*') if p.is_file()}
    if observed.keys() != expected.keys():
        raise ValueError('Cobertura diferencial distinta')
    for path, item in expected.items():
        p = observed[path]
        if p.is_symlink() or p.resolve() != p.absolute() or digest(p.read_bytes()) != item['sha256']:
            raise ValueError('Identidad diferencial distinta: ' + path)
    return len(expected)

"""Expediente explícito de migración experimental, no adjudicación."""
import hashlib
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'inc-0015'))
from legacy_adapter import normalize_legacy


def digest(raw):
    return hashlib.sha256(raw).hexdigest()


def migrate(raw, authority_bytes, expected_authority_sha256, validate):
    """Conserva bytes y procedencia; no confiere permiso operativo."""
    if digest(authority_bytes) != expected_authority_sha256:
        raise ValueError('Identidad de fuente de migración incorrecta')

    def unique(pairs):
        data = {}
        for key, value in pairs:
            if key in data:
                raise ValueError('Clave duplicada de fuente')
            data[key] = value
        return data

    authority = json.loads(authority_bytes, object_pairs_hook=unique)
    if (not isinstance(authority, dict)
            or authority.get('purpose') != 'experimental_fixture_migration'
            or not isinstance(authority.get('id'), str)
            or not authority['id']
            or authority.get('original_sha256') != digest(raw)):
        raise ValueError('Fuente no corresponde al fixture experimental')
    plan = normalize_legacy(raw, authority['original_sha256'])
    validate(plan, ['all'])
    derived = (json.dumps(plan, sort_keys=True, ensure_ascii=False,
                          separators=(',', ':')) + '\n').encode('utf-8')
    record = {
        'authority_id': authority['id'],
        'authority_sha256': expected_authority_sha256,
        'original_sha256': digest(raw),
        'derived_sha256': digest(derived),
        'mechanism': 'inc-0015/legacy_adapter.normalize_legacy',
        'mechanism_sha256': digest((Path(__file__).resolve().parents[1] /
                                    'inc-0015/legacy_adapter.py').read_bytes()),
        'serialization': 'utf8_sorted_keys_compact_final_lf',
        'state': 'experimental_only_no_operation_admission',
    }
    return raw, derived, authority_bytes, record

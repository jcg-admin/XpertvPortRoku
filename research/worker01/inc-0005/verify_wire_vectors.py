"""Verifica fixtures compartidos, no el protocolo ni el runtime Roku."""
import hashlib
import json
import pathlib
import re
import subprocess

ROOT = pathlib.Path(__file__).parent
FIELDS = {'urls', 'headerList', 'headers', 'title', 'audioInfo', 'startSec'}


def unique_pairs(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError('duplicate_key')
        result[key] = value
    return result


def reject_constant(value):
    raise ValueError('unsupported_number')


def strict_load(raw):
    result = json.loads(raw, object_pairs_hook=unique_pairs,
                        parse_constant=reject_constant)
    # La codificación estricta rechaza sustitutos Unicode aislados.
    try:
        json.dumps(result, ensure_ascii=False).encode('utf-8')
    except UnicodeEncodeError as exc:
        raise ValueError('malformed_unicode') from exc
    return result


def validate_payload(obj):
    if type(obj) is not dict or set(obj) != FIELDS:
        raise ValueError('payload_fields')
    if (type(obj['urls']) is not list or
            not all(type(x) is str for x in obj['urls']) or
            type(obj['headerList']) is not list or
            type(obj['title']) is not str or
            type(obj['audioInfo']) is not str):
        raise ValueError('payload_types')
    n = obj['startSec']
    if type(n) is not int or not 0 <= n <= 2147483647:
        raise ValueError('start_sec')
    for mapping in [obj['headers'], *obj['headerList']]:
        if type(mapping) is not dict or not all(
                type(v) is str for v in mapping.values()):
            raise ValueError('header_types')
        names = [k.lower() for k in mapping]
        if len(set(names)) != len(names):
            raise ValueError('header_collision')


def canonical_fixture(value):
    # Subconjunto acotado: strings, int32, listas y objetos.
    # No es un serializador RFC 8785 de uso general.
    if type(value) is dict:
        keys = sorted(value, key=lambda k: k.encode('utf-16-be'))
        return '{' + ','.join(canonical_fixture(k) + ':' +
                              canonical_fixture(value[k]) for k in keys) + '}'
    if type(value) is list:
        return '[' + ','.join(map(canonical_fixture, value)) + ']'
    if type(value) is str or type(value) is int:
        return json.dumps(value, ensure_ascii=False, separators=(',', ':'))
    raise ValueError('outside_fixture_subset')


NODE_REFERENCE = r'''
const fs = require('fs');
const crypto = require('crypto');
const raw = fs.readFileSync(0, 'utf8');
function serialize(v) {
  if (Array.isArray(v)) return '['+v.map(serialize).join(',')+']';
  if (v !== null && typeof v === 'object')
    return '{'+Object.keys(v).sort().map(k => JSON.stringify(k)+':'+serialize(v[k])).join(',')+'}';
  return JSON.stringify(v);
}
const b = Buffer.from(serialize(JSON.parse(raw)), 'utf8');
console.log(JSON.stringify({hex:b.toString('hex'),sha256:crypto.createHash('sha256').update(b).digest('hex')}));
'''


def main():
    vectors = json.loads((ROOT / 'wire-vectors.json').read_text())
    seen = {}
    for item in vectors['canonicalization']:
        ident = item['id']
        try:
            obj = strict_load(item['raw_json'])
            if item['domain'] == 'payload':
                validate_payload(obj)
            canonical = canonical_fixture(obj).encode('utf-8')
        except ValueError as exc:
            assert item.get('reject') == str(exc), (ident, str(exc))
            print(ident, 'PASS reject', exc)
            continue
        assert 'reject' not in item, ident
        digest = hashlib.sha256(canonical).hexdigest()
        assert canonical.hex() == item['canonical_utf8_hex'], ident
        assert digest == item['sha256'], ident
        other = json.loads(subprocess.check_output(
            ['node', '-e', NODE_REFERENCE], input=item['raw_json'].encode()))
        assert other == {'hex': canonical.hex(), 'sha256': digest}, ident
        seen[ident] = digest
        print(ident, 'PASS Python/Node', digest)
    for relation in vectors['relations']:
        equal = seen[relation['left']] == seen[relation['right']]
        assert equal == relation['equal'], relation
        print(relation['left'], relation['right'], 'PASS relation', equal)
    # La tabla de estados es un fixture de expectativas, no un parser.
    annex = json.loads((ROOT / 'annex-reference.json').read_text())
    for item in vectors['status_expectations']:
        table = annex['C03']['status_table'][item['route']]
        assert item['expected'] == table[str(item['http'])]
    print('Status table fixture entries:', len(vectors['status_expectations']))
    print('No BrightScript or C# runtime executed.')


if __name__ == '__main__':
    main()

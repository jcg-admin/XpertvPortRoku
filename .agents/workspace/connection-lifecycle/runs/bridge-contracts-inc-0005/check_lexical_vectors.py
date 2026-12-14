"""Comprueba casos léxicos adicionales; no ejecuta codecs productivos."""
import hashlib
import json
from pathlib import Path
import re
import sys

FIELDS = {'urls', 'headerList', 'headers', 'title', 'audioInfo', 'startSec'}
CORPUS_SHA = ('23ed1e98338c14338e7b0359bed555c68a7663306da8422a0a'
              '547b343f3e61b8')


def pairs_unique(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError('duplicate_key')
        result[key] = value
    return result


def integer_token(token):
    if not re.fullmatch(r'0|[1-9][0-9]*', token):
        raise ValueError('integer_token')
    value = int(token)
    if value > 2147483647:
        raise ValueError('integer_range')
    return value


def reject_number(_token):
    raise ValueError('integer_token')


def validate(raw):
    obj = json.loads(raw.decode('utf-8', errors='strict'),
                     object_pairs_hook=pairs_unique,
                     parse_int=integer_token, parse_float=reject_number,
                     parse_constant=reject_number)
    if type(obj) is not dict or set(obj) != FIELDS:
        raise ValueError('payload_fields')
    if (type(obj['startSec']) is not int or
            type(obj['title']) is not str or
            type(obj['audioInfo']) is not str or
            type(obj['urls']) is not list or
            any(type(x) is not str for x in obj['urls']) or
            type(obj['headerList']) is not list):
        raise ValueError('payload_types')
    # Los mapas se validan antes de cualquier conversión de cabeceras.
    for mapping in [obj['headers'], *obj['headerList']]:
        if (type(mapping) is not dict or
                any(type(v) is not str for v in mapping.values())):
            raise ValueError('header_types')
        if len({k.lower() for k in mapping}) != len(mapping):
            raise ValueError('header_collision')
    json.dumps(obj, ensure_ascii=False).encode('utf-8', errors='strict')
    return obj['startSec']


def main():
    corpus = Path(sys.argv[1]).read_bytes()
    assert hashlib.sha256(corpus).hexdigest() == CORPUS_SHA
    source = json.loads(corpus)['canonicalization'][0]['raw_json']
    assert re.search(r'"startSec"\s*:\s*0(?=\s*[,}])', source)
    fixture = json.loads(Path(__file__).with_name(
        'lexical-vectors.json').read_text())
    for case in fixture['cases']:
        raw = re.sub(r'("startSec"\s*:\s*)0(?=\s*[,}])',
                     lambda m: m[1] + case['token'], source, count=1)
        try:
            value = validate(raw.encode('utf-8'))
            actual = {'accept': value}
        except (ValueError, UnicodeError) as exc:
            actual = {'reject': str(exc)}
        assert actual == case['expected'], (case['id'], actual)
        print(case['id'], 'PASS', json.dumps(actual))
    # UTF-8 inválido debe fallar antes de deserializar.
    try:
        validate(source.encode('utf-8').replace(b'Caf', b'\xffaf', 1))
    except UnicodeDecodeError:
        print('LX-13 PASS invalid_utf8')
    else:
        raise AssertionError('LX-13 invalid UTF-8 accepted')
    print('13 reference checks; no C# or BrightScript executed')


if __name__ == '__main__':
    main()

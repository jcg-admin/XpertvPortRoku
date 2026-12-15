"""Cualificación sintética; no ejecuta fuentes productivas."""

def visible_etag(headers):
    values = [value for key, value in headers if key.lower() == 'etag']
    if len(set(values)) > 1:
        return {'accepted': False, 'etag': None, 'strong_witness': False}
    value = values[0] if values else ''
    return {'accepted': True, 'etag': value,
            'strong_witness': bool(value and not value.startswith('W/'))}


class TempDouble:
    def __init__(self):
        self.exists = True
        self.cancel_requested = 0
        self.delete_requested = 0

    def cancel(self):
        self.cancel_requested += 1

    def delete(self, success):
        self.delete_requested += 1
        if success:
            self.exists = False


def observe(data):
    kind = data['kind']
    if kind == 'etag':
        return [visible_etag(headers) for headers in data['maps']]
    if kind == 'entity':
        a, b = data['samples']
        comparable = bool(a['etag'] and b['etag'])
        return {'total_equal': a['total'] == b['total'],
                'passes_visible_guard': a['total'] == b['total'] and (not comparable or a['etag'] == b['etag']),
                'entity_equal': a['entity'] == b['entity']}
    if kind == 'pts':
        sequences = data['sequences']
        estimates = [(s[-1] - s[0]) // 90000 for s in sequences]
        if data.get('bad'):
            return {'continuous': all(value > 0 for value in estimates)}
        return {'estimates': estimates,
                'monotonic': [all(a < b for a, b in zip(s, s[1:])) for s in sequences]}
    temporary = TempDouble()
    for op, value in data['operations']:
        if op == 'cancel': temporary.cancel()
        else: temporary.delete(value)
    if data.get('bad'):
        return {'exists': not bool(temporary.delete_requested)}
    return vars(temporary)


if __name__ == '__main__':
    # No hay red, procesos ni escritura externa; salida JSON reproducible.
    import json
    import sys
    from pathlib import Path

    fixtures = json.loads(Path(__file__).with_name('fixtures.json').read_text(encoding='utf-8'))
    results = []
    for test in fixtures['cases']:
        try:
            observed = observe(test['input'])
            equal = observed == test['expected']
            negative = test.get('negative', False)
            verdict = ('NEGATIVE_REJECTED' if not equal else 'NEGATIVE_UNDETECTED') if negative else ('PASS_MODEL' if equal else 'RED')
            results.append({'id': test['id'], 'hypothesis': test['hypothesis'],
                            'expected': test['expected'], 'observed': observed,
                            'equal': equal, 'verdict': verdict})
        except Exception as exc:
            results.append({'id': test['id'], 'hypothesis': test['hypothesis'],
                            'expected': test['expected'], 'observed': None,
                            'verdict': 'ERROR', 'error': repr(exc)})
    report = {'task': fixtures['task'], 'classification': 'MODEL_ORACLE_ONLY',
              'python': sys.version.split()[0], 'results': results}
    print(json.dumps(report, ensure_ascii=False, indent=2))
    sys.exit(int(any(r['verdict'] not in ('PASS_MODEL', 'NEGATIVE_REJECTED') for r in results)))

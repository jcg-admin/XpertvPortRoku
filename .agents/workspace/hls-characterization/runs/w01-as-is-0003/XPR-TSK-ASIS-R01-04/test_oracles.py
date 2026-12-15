"""Cualificación sintética; no ejecuta fuentes productivas."""

from itertools import product


def compare(left, right):
    """Distingue testigos de instancia, no identidad del Task local."""
    a, b = left.get('provenance'), right.get('provenance')
    return {'same_projection': (left['window'], left['time']) ==
            (right['window'], right['time']),
            'identity': 'unknown' if a is None or b is None else
            ('same' if a == b else 'different')}


def observe(data):
    if 'property' in data:
        total = indistinguishable = correct = 0
        for window, time, local in product(data['windows'], data['times'], data['locals']):
            left = {'window': window, 'time': time, 'local': local, 'provenance': None}
            right = dict(left, local=local + '-other')
            total += 1
            indistinguishable += compare(left, right)['same_projection']
            left['provenance'], right['provenance'] = 'origin-a', 'origin-b'
            correct += compare(left, right)['identity'] == 'different'
        return {'pairs': total, 'equal_without_provenance': indistinguishable,
                'different_with_provenance': correct}
    left, right = data['left'], data['right']
    if data.get('bad') == 'time':
        return {'identity': 'different' if right['time'] >= 25 else 'same'}
    if data.get('bad') == 'window':
        return {'identity': 'same' if left['window'] == right['window'] else 'different'}
    return compare(left, right)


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

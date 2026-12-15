"""Cualificación sintética; no ejecuta fuentes productivas."""

class ResourceDouble:
    """Solicitud y confirmación de cierre son contadores distintos."""
    def __init__(self, identity):
        self.identity = identity
        self.requested = 0
        self.confirmed = 0

    def close(self, confirm):
        self.requested += 1
        self.confirmed += int(confirm)


def observe(data):
    resources = {key: ResourceDouble(key) for key in ('listener-L', 'client-A', 'successor-B', 'upstream-U')}
    consumed = accepted = published = delivered = stops = 0
    order = []
    for kind, value in data['operations']:
        order.append(kind)
        if kind == 'consume': consumed += value
        elif kind == 'accept': accepted += value
        elif kind == 'publish': published += value
        elif kind == 'deliver': delivered += value
        elif kind == 'stop': stops += value
        elif kind == 'close': resources[value[0]].close(value[1])
    if data.get('bad') == 'delivery': return {'delivered': accepted}
    if data.get('bad') == 'stop': return {'confirmed': bool(stops)}
    return {'consumed': consumed, 'accepted': accepted, 'published': published,
            'delivered': delivered, 'stop_requests': stops, 'order': order,
            'closes': {key: [r.requested, r.confirmed] for key, r in resources.items()}}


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

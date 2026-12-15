"""Cualificación sintética; no ejecuta fuentes productivas."""

from collections import deque


class BridgeDouble:
    """Modelo acotado a guardas y destinos; no ejecuta HTTP."""
    def __init__(self, data):
        self.owner = data.get('owner', 'A')
        self.generation = data.get('generation', 8)
        self.captured = data.get('captured', 'H1')
        self.config = data.get('config', 'H2')
        self.sid = data.get('sid', '')
        self.pending = data.get('seek', 0)
        self.requests, self.effects, self.trace = [], [], []
        self.stop_requested = False

    def retire(self):
        self.stop_requested = self.owner is not None
        self.owner = None
        if self.sid:
            host = self.captured or self.config
            if host:
                self.requests.append({'action': 'stop', 'host': host, 'sid': self.sid})
            self.sid = ''
            self.captured = ''

    def result(self, event):
        admitted = self.owner is not None and event['node'] == self.owner and event['generation'] == self.generation
        if admitted and event['ok'] and event['url']:
            self.sid = event['sid']
            self.effects.append(event['url'])
        self.trace.append({'operation': event['operation'], 'node': event['node'],
                           'generation': event['generation'], 'owner': self.owner,
                           'admitted': admitted})

    def playing(self, event):
        # En el fragmento VOD inspeccionado no se cerca el nodo del evento.
        if event['state'] == 'playing' and self.pending > 0:
            self.effects.append({'seek_current_video': self.pending})
            self.pending = 0


def observe(data):
    if data.get('bad'):
        event = data['events'][0]
        return {'admitted': event['sid'] == data['sid'] if data['bad'] == 'sid' else event['status'] == 200}
    model = BridgeDouble(data)
    queue = deque(data['events'])
    while queue:
        event = queue.popleft()
        if event['kind'] == 'retire':
            model.retire()
        elif event['kind'] == 'result':
            model.result(event)
        else:
            model.playing(event)
    return {'requests': model.requests, 'effects': model.effects, 'trace': model.trace,
            'stop_requested': model.stop_requested, 'pending_seek': model.pending,
            'owner': model.owner}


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

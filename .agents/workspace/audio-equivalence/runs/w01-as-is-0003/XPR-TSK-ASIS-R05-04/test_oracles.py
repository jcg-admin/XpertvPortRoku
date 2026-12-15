"""Cualificación sintética; no ejecuta fuentes productivas."""

class InventoryDouble:
    """Mantiene inventario observado y preferencia solicitada por separado."""
    def __init__(self, preference):
        self.owner = None
        self.inventory_owner = None
        self.tracks = None
        self.index = -1
        self.preference = preference

    def snapshot(self):
        if self.tracks is None:
            state = 'unknown'
        elif self.inventory_owner != self.owner:
            state = 'retained'
        elif not self.tracks:
            state = 'empty'
        elif self.index == -1:
            state = 'unselected'
        else:
            state = 'selected'
        selected = self.tracks[self.index] if self.tracks and 0 <= self.index < len(self.tracks) else None
        return {'state': state, 'owner': self.owner, 'inventory_owner': self.inventory_owner,
                'selected': selected, 'index': self.index, 'preference': self.preference,
                'audible': None}

    def apply(self, event):
        kind = event['kind']
        if kind == 'replace':
            self.owner = event['owner']
        elif kind == 'observe' and event['owner'] == self.owner:
            if -1 <= event['index'] < len(event['tracks']):
                self.tracks, self.index = event['tracks'], event['index']
                self.inventory_owner = self.owner
        elif kind == 'prefer':
            self.preference = event['index']
        elif kind == 'direct':
            self.owner = self.inventory_owner = self.tracks = None
            self.index = 0
        return self.snapshot()


def observe(data):
    if data.get('bad'):
        a, b = data['tracks']
        return {'same_track': (a['pid'], a['ordinal'], a['language']) ==
                (b['pid'], b['ordinal'], b['language'])}
    if 'desktop' in data:
        record = data['desktop']
        return {'outputs': record['output_tracks'], 'distinct_pids': len(set(record['segment_pids'])),
                'spanish': record['languages'].count('spa'), 'audible': None,
                'mapping': record['input_audio_ordinals']}
    inv = InventoryDouble(data['preference'])
    return [inv.apply(event) for event in data['events']]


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

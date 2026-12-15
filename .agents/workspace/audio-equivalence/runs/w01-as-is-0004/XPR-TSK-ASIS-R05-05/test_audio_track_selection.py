"""Contrasta inventario de audio, propietario y preferencia solicitada."""

import json
import sys
from pathlib import Path


class AudioInventoryDouble:
    """Mantenga inventario observado y preferencia por separado."""

    def __init__(self, preference):
        """Inicialice inventario desconocido y preferencia solicitada."""
        self.owner = None
        self.inventory_owner = None
        self.tracks = None
        self.index = -1
        self.preference = preference

    def snapshot(self):
        """Proyecte estado e índice sin afirmar una salida audible."""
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
        selected = None
        if self.tracks and 0 <= self.index < len(self.tracks):
            selected = self.tracks[self.index]
        return {'state': state, 'owner': self.owner,
                'inventory_owner': self.inventory_owner,
                'selected': selected, 'index': self.index,
                'preference': self.preference, 'audible': None}

    def apply_inventory_event(self, event):
        """Aplique un evento sintético con guarda de propietario."""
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


def summarize_desktop_record(record):
    """Resuma el registro histórico sin inferir equivalencia audible."""
    return {'outputs': record['output_tracks'],
            'distinct_pids': len(set(record['segment_pids'])),
            'spanish': record['languages'].count('spa'), 'audible': None,
            'mapping': record['input_audio_ordinals']}


def evaluate_audio_scenario(scenario):
    """Evalúe inventario y selección en el modelo, no en Roku."""
    classifier = scenario.get('bad')
    if classifier and classifier != 'preference':
        left, right = scenario['tracks']
        left_identity = (left['pid'], left['ordinal'], left['language'])
        right_identity = (right['pid'], right['ordinal'], right['language'])
        return {'same_track': left_identity == right_identity}
    if 'desktop' in scenario:
        return summarize_desktop_record(scenario['desktop'])
    inventory = AudioInventoryDouble(scenario['preference'])
    snapshots = [inventory.apply_inventory_event(event)
                 for event in scenario['events']]
    if classifier == 'preference':
        return {'selection_confirmed': inventory.preference >= 0}
    if scenario.get('projection') == 'selection':
        return {'selection_confirmed': bool(
            inventory.snapshot()['selected'] is not None
            and inventory.inventory_owner == inventory.owner)}
    return snapshots


def evaluate_case(scenario):
    """Compare la observación con la expectativa congelada."""
    try:
        observed = evaluate_audio_scenario(scenario['input'])
        equal = observed == scenario['expected']
        if scenario.get('negative', False):
            verdict = 'NEGATIVE_UNDETECTED' if equal else 'NEGATIVE_REJECTED'
        else:
            verdict = 'PASS_MODEL' if equal else 'RED'
        return {'id': scenario['id'], 'hypothesis': scenario['hypothesis'],
                'expected': scenario['expected'], 'observed': observed,
                'equal': equal, 'verdict': verdict}
    except Exception as error:
        return {'id': scenario['id'], 'hypothesis': scenario['hypothesis'],
                'expected': scenario['expected'], 'observed': None,
                'verdict': 'ERROR', 'error': repr(error)}


def main():
    """Lea fixtures locales, emita JSON y reporte fallos inesperados."""
    fixture_path = Path(__file__).with_name('fixtures.json')
    fixtures = json.loads(fixture_path.read_text(encoding='utf-8'))
    results = [evaluate_case(scenario) for scenario in fixtures['cases']]
    report = {'task': fixtures['task'], 'classification': 'MODEL_ORACLE_ONLY',
              'python': sys.version.split()[0], 'results': results}
    print(json.dumps(report, ensure_ascii=False, indent=2))
    accepted_verdicts = ('PASS_MODEL', 'NEGATIVE_REJECTED')
    return int(any(result['verdict'] not in accepted_verdicts
                   for result in results))


if __name__ == '__main__':
    sys.exit(main())

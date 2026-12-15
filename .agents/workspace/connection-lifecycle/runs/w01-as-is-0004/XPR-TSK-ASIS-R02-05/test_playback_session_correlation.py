"""Contrasta vigencia, resultado Bridge y consumo de seek en memoria."""

import json
import sys
from collections import deque
from pathlib import Path


class PlaybackSessionDouble:
    """Modele guardas y efectos registrados sin ejecutar HTTP."""

    def __init__(self, scenario):
        """Inicialice propietario, destinos y efectos del escenario."""
        self.owner = scenario.get('owner', 'A')
        self.generation = scenario.get('generation', 8)
        self.captured_host = scenario.get('captured', 'H1')
        self.configured_host = scenario.get('config', 'H2')
        self.sid = scenario.get('sid', '')
        self.pending_seek = scenario.get('seek', 0)
        self.requests, self.effects, self.trace = [], [], []
        self.stop_requested = False

    def retire_owner(self):
        """Retire el propietario y registre STOP cuando hay destino y SID."""
        self.stop_requested = self.owner is not None
        self.owner = None
        if self.sid:
            host = self.captured_host or self.configured_host
            if host:
                self.requests.append({'action': 'stop', 'host': host,
                                      'sid': self.sid})
            self.sid = ''
            self.captured_host = ''

    def admit_session_result(self, event):
        """Registre admisión por nodo y generación, y efecto positivo."""
        admitted = (
            self.owner is not None and event['node'] == self.owner
            and event['generation'] == self.generation
        )
        if admitted and event['ok'] and event['url']:
            self.sid = event['sid']
            self.effects.append(event['url'])
        self.trace.append({
            'operation': event['operation'], 'node': event['node'],
            'generation': event['generation'], 'owner': self.owner,
            'admitted': admitted,
        })

    def consume_playing_event(self, event):
        """Registre consumo de seek sin atribuir procedencia nativa."""
        if event['state'] == 'playing' and self.pending_seek > 0:
            self.effects.append({'seek_current_video': self.pending_seek})
            self.pending_seek = 0


def evaluate_session_scenario(scenario):
    """Procese eventos sintéticos y conserve el formato histórico."""
    classifier = scenario.get('bad')
    if classifier:
        event = scenario['events'][0]
        if classifier == 'sid':
            admitted = event['sid'] == scenario['sid']
        elif classifier == 'owner':
            admitted = event['node'] == scenario.get('owner', 'A')
        else:
            admitted = event['status'] == 200
        return {'admitted': admitted}
    session = PlaybackSessionDouble(scenario)
    queue = deque(scenario['events'])
    while queue:
        event = queue.popleft()
        if event['kind'] == 'retire':
            session.retire_owner()
        elif event['kind'] == 'result':
            session.admit_session_result(event)
        else:
            session.consume_playing_event(event)
    return {
        'requests': session.requests, 'effects': session.effects,
        'trace': session.trace, 'stop_requested': session.stop_requested,
        'pending_seek': session.pending_seek, 'owner': session.owner,
    }


def evaluate_case(scenario):
    """Compare la observación con la expectativa congelada."""
    try:
        observed = evaluate_session_scenario(scenario['input'])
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

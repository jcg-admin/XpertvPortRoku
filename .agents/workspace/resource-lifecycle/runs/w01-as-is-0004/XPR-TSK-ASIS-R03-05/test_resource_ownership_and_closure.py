"""Contrasta responsabilidad y cierre confirmado por recurso simulado."""

import json
import sys
from pathlib import Path


class ResourceDouble:
    """Mantenga solicitud y confirmación separadas por identidad."""

    def __init__(self, identity):
        """Inicialice los contadores de un recurso específico."""
        self.identity = identity
        self.requested = 0
        self.confirmed = 0

    def request_closure(self, confirm):
        """Registre la solicitud y su confirmación inmediata simulada."""
        self.requested += 1
        self.confirmed += int(confirm)

    def confirm_closure(self):
        """Registre confirmación diferida de una solicitud pendiente."""
        if self.confirmed < self.requested:
            self.confirmed += 1


def evaluate_resource_scenario(scenario):
    """Distinga contadores de flujo e identidades de cierre."""
    if 'paired_operations' in scenario:
        left, right = [evaluate_resource_scenario({'operations': steps})
                       for steps in scenario['paired_operations']]
        left_closures = left['closes']
        right_closures = right['closes']
        left_total = sum(counts[1] for counts in left_closures.values())
        right_total = sum(counts[1] for counts in right_closures.values())
        return {'equal_totals': left_total == right_total,
                'same_resources': left_closures == right_closures}
    identities = ('listener-L', 'client-A', 'successor-B', 'upstream-U')
    resources = {key: ResourceDouble(key) for key in identities}
    consumed = accepted = published = delivered = stops = 0
    order = []
    for operation, value in scenario['operations']:
        order.append(operation)
        if operation == 'consume':
            consumed += value
        elif operation == 'accept':
            accepted += value
        elif operation == 'publish':
            published += value
        elif operation == 'deliver':
            delivered += value
        elif operation == 'stop':
            stops += value
        elif operation == 'close':
            resources[value[0]].request_closure(value[1])
        elif operation == 'confirm':
            resources[value].confirm_closure()
    classifier = scenario.get('bad')
    if classifier == 'delivery':
        return {'delivered': accepted}
    if classifier == 'stop':
        return {'confirmed': bool(stops)}
    closures = {key: [resource.requested, resource.confirmed]
                for key, resource in resources.items()}
    if classifier == 'aggregate_closure':
        # Clasificador deliberadamente incorrecto: pierde la identidad.
        return {'successor_confirmed': bool(sum(
            resource.confirmed for resource in resources.values()))}
    if scenario.get('projection') == 'successor':
        return {'successor_confirmed': bool(
            resources['successor-B'].confirmed)}
    return {'consumed': consumed, 'accepted': accepted,
            'published': published, 'delivered': delivered,
            'stop_requests': stops, 'order': order, 'closes': closures}


def evaluate_case(scenario):
    """Compare la observación con la expectativa congelada."""
    try:
        observed = evaluate_resource_scenario(scenario['input'])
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

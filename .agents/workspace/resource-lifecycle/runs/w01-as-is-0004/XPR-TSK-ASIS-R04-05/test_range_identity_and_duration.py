"""Contrasta identidad visible Range, PTS y cancelación simulada."""

import json
import sys
from pathlib import Path


def classify_visible_etag(headers):
    """Clasifique testigos visibles sin validar HTTP completamente."""
    values = [value for key, value in headers if key.lower() == 'etag']
    if len(set(values)) > 1:
        return {'accepted': False, 'etag': None, 'strong_witness': False}
    value = values[0] if values else ''
    return {'accepted': True, 'etag': value,
            'strong_witness': bool(value and not value.startswith('W/'))}


class TemporaryResourceDouble:
    """Distinga solicitudes de cancelación y borrado de su efecto."""

    def __init__(self):
        """Inicialice un temporal en memoria, sin archivos multimedia."""
        self.exists = True
        self.cancel_requested = 0
        self.delete_requested = 0

    def request_cancellation(self):
        """Registre una solicitud sin inferir terminación."""
        self.cancel_requested += 1

    def request_deletion(self, success):
        """Registre el borrado y la ausencia sólo si hay éxito simulado."""
        self.delete_requested += 1
        if success:
            self.exists = False


def compare_entity_samples(samples):
    """Distinga la guarda visible de la identidad hipotética de entidad."""
    left, right = samples
    comparable = bool(left['etag'] and right['etag'])
    total_equal = left['total'] == right['total']
    passes_guard = total_equal and (
        not comparable or left['etag'] == right['etag']
    )
    return {'total_equal': total_equal, 'passes_visible_guard': passes_guard,
            'entity_equal': left['entity'] == right['entity']}


def evaluate_pts_sequences(sequences, classifier):
    """Compare estimación por extremos y monotonía estricta del fixture."""
    estimates = [(sequence[-1] - sequence[0]) // 90000
                 for sequence in sequences]
    if classifier:
        return {'continuous': all(value > 0 for value in estimates)}
    monotonic = [all(left < right for left, right in zip(
        sequence, sequence[1:])) for sequence in sequences]
    return {'estimates': estimates, 'monotonic': monotonic}


def evaluate_range_scenario(scenario):
    """Evalúe las fronteras Range, PTS y temporal en memoria."""
    kind = scenario['kind']
    if kind == 'etag':
        return [classify_visible_etag(headers) for headers in scenario['maps']]
    if kind == 'entity':
        result = compare_entity_samples(scenario['samples'])
        if scenario.get('bad') == 'size':
            return {'entity_equal': result['total_equal']}
        return result
    if kind == 'pts':
        return evaluate_pts_sequences(scenario['sequences'],
                                      scenario.get('bad'))
    temporary = TemporaryResourceDouble()
    for operation, value in scenario['operations']:
        if operation == 'cancel':
            temporary.request_cancellation()
        else:
            temporary.request_deletion(value)
    if scenario.get('bad'):
        return {'exists': not bool(temporary.delete_requested)}
    return vars(temporary)


def evaluate_case(scenario):
    """Compare la observación con la expectativa congelada."""
    try:
        observed = evaluate_range_scenario(scenario['input'])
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

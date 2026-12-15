"""Contrasta identidad de instancia HLS mediante testigos hipotéticos."""

import json
import sys
from itertools import product
from pathlib import Path


def compare_instance_witnesses(left, right):
    """Distinga procedencia remota de la proyección local."""
    left_witness = left.get('provenance')
    right_witness = right.get('provenance')
    if left_witness is None or right_witness is None:
        identity = 'unknown'
    elif left_witness == right_witness:
        identity = 'same'
    else:
        identity = 'different'
    return {
        'same_projection': (left['window'], left['time']) == (
            right['window'], right['time']),
        'identity': identity,
    }


def count_instance_pairs(scenario):
    """Cuantifique las parejas de proyecciones y testigos distintos."""
    total = indistinguishable = correct = 0
    configurations = product(
        scenario['windows'], scenario['times'], scenario['locals']
    )
    for window, time, local in configurations:
        left = {'window': window, 'time': time, 'local': local,
                'provenance': None}
        right = dict(left, local=local + '-other')
        total += 1
        comparison = compare_instance_witnesses(left, right)
        indistinguishable += comparison['same_projection']
        left['provenance'], right['provenance'] = 'origin-a', 'origin-b'
        comparison = compare_instance_witnesses(left, right)
        correct += comparison['identity'] == 'different'
    return {'pairs': total, 'equal_without_provenance': indistinguishable,
            'different_with_provenance': correct}


def evaluate_instance_scenario(scenario):
    """Evalúe identidad y clasificadores insuficientes sin red."""
    if 'property' in scenario:
        return count_instance_pairs(scenario)
    left, right = scenario['left'], scenario['right']
    classifier = scenario.get('bad')
    if classifier == 'time':
        return {'identity': 'different' if right['time'] >= 25 else 'same'}
    if classifier == 'window':
        same_window = left['window'] == right['window']
        return {'identity': 'same' if same_window else 'different'}
    if classifier == 'local':
        same_task = left['local'] == right['local']
        return {'identity': 'same' if same_task else 'different'}
    return compare_instance_witnesses(left, right)


def evaluate_case(scenario):
    """Compare la observación con la expectativa congelada."""
    try:
        observed = evaluate_instance_scenario(scenario['input'])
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

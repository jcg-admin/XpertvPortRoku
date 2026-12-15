"""Reproducir fixtures originales sin alterar sus expectativas."""

import argparse
import json
import platform
from pathlib import Path

from method_identity_and_harness_coverage import evaluate_method_identity


def evaluate_population(population, defective_control):
    """Obtener resultados con las claves de evidencia histórica intactas."""
    results = []
    for fixture in population['cases']:
        observed = evaluate_method_identity(
            fixture['input'], defective_control
        )
        results.append({
            'id': fixture['id'], 'family': fixture['family'],
            'expected': fixture['expected'], 'observed': observed,
            'pass': observed == fixture['expected'],
        })
    return results


def main():
    """Leer la población y emitir el resultado reproducible en JSON."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('fixtures', type=Path)
    parser.add_argument('mode', choices=('red', 'green'))
    arguments = parser.parse_args()
    population = json.loads(arguments.fixtures.read_text(encoding='utf-8'))
    results = evaluate_population(population, arguments.mode == 'red')
    output = {
        'python': platform.python_version(), 'mode': arguments.mode,
        'model': population['model'], 'results': results,
        'passed': sum(result['pass'] for result in results),
        'total': len(results),
    }
    print(json.dumps(output, ensure_ascii=False, indent=2, sort_keys=True))
    return int(output['passed'] != output['total'])


if __name__ == '__main__':
    raise SystemExit(main())

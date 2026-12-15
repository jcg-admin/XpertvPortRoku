"""Ejecutar controles puros sobre el mapa de reubicación."""

import argparse
import json
from pathlib import Path

from relocation_identity_resolution import resolve_relocation


def verify_cases(inventory):
    """Probar cada ruta trasladada y cuatro controles negativos."""
    moved = [
        row for row in inventory['routes']
        if row['disposition'] == 'MOVED_IN_ISOLATED_LAB'
    ]
    relocation_map = {row['source']: row['destination'] for row in moved}
    observed = {
        row['destination']: row['destination_identity']['sha256']
        for row in moved
    }
    for row in moved:
        assert resolve_relocation(
            row['source'], relocation_map, row['identity']['sha256'], observed
        ) == row['destination']
    first = moved[0]
    source, target = first['source'], first['destination']
    digest = first['identity']['sha256']
    cases = {
        'missing target': (relocation_map, {}),
        'target collision': (dict(relocation_map, foreign=target), observed),
        'target digest mismatch': (relocation_map, dict(observed, **{
            target: 'invalid digest'
        })),
        'stale source path': (
            relocation_map, dict(observed, **{source: digest})
        ),
    }
    results = {}
    for expected, (candidate_map, candidate_observed) in cases.items():
        try:
            resolve_relocation(
                source, candidate_map, digest, candidate_observed
            )
        except ValueError as error:
            results[expected] = str(error) == expected
        else:
            results[expected] = False
    assert all(results.values())
    return {'positive': len(moved), 'negative': results}


def main():
    """Leer el inventario persistido y publicar observaciones."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('inventory', type=Path)
    arguments = parser.parse_args()
    inventory = json.loads(arguments.inventory.read_text(encoding='utf-8'))
    print(json.dumps(verify_cases(inventory), sort_keys=True, indent=2))


if __name__ == '__main__':
    main()

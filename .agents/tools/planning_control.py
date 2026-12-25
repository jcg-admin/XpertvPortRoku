"""Verificación local de planificación candidata; no otorga autoridad."""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BACKLOG = 'doc/project-management/planning/backlog/coordination-backlog.json'
WORKFLOW = '.agents/workflows/plan-execute-replan.json'
TERMINAL = {'accepted', 'integrated', 'released'}
EXPECTED = {f'{prefix}-{n:02}' for prefix, count in
            [('PLN', 18), ('AGT', 16), ('AIE', 24)]
            for n in range(1, count + 1)}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def validate(backlog):
    """Comprueba relaciones y cobertura; la forma se valida por esquema."""
    items = backlog['items']
    indexed = {item['id']: item for item in items}
    require(len(items) == len(indexed), 'Identidad duplicada')
    sources = [s for item in items for s in item['source_ids']]
    require(len(sources) == len(set(sources)) and set(sources) == EXPECTED,
            'Cobertura de fuentes inválida')
    for item in items:
        require(len(item['dependencies']) == len(set(item['dependencies'])),
                'Dependencia duplicada')
        require(set(item['dependencies']) <= indexed.keys(),
                'Dependencia no identificada')
        if item['state'] in TERMINAL:
            require(item['evidence'] and item['authorization'] == 'authorized'
                    and not item['blockers'], 'Terminación sin evidencia')
    visited, active = set(), set()

    def visit(identity):
        require(identity not in active, 'Dependencias cíclicas')
        if identity in visited:
            return
        active.add(identity)
        for dependency in indexed[identity]['dependencies']:
            visit(dependency)
        active.remove(identity)
        visited.add(identity)

    for identity in indexed:
        visit(identity)
    return indexed


def eligible(backlog):
    """Filtra declaraciones del registro; no comprueba autoridad externa."""
    indexed = validate(backlog)
    items = [item for item in indexed.values()
             if item['state'] == 'ready'
             and item['authorization'] == 'authorized'
             and not item['blockers'] and item['acceptance']
             and all(indexed[d]['state'] in TERMINAL
                     for d in item['dependencies'])]
    return [item['id'] for item in sorted(
        items, key=lambda item: (item['priority'], item['id']))]


def permits(workflow, source, target, declared_guards):
    """Prueba la transición conceptual, no autentica sus guardas."""
    return (target in workflow['transitions'].get(source, [])
            and set(workflow['guards'].get(target, []))
            <= set(declared_guards))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('command', choices=['check', 'eligible'])
    args = parser.parse_args()
    backlog = json.loads((ROOT / BACKLOG).read_text())
    indexed = validate(backlog)
    result = {'items': len(indexed), 'source_ids': len(EXPECTED),
              'eligible_by_declared_state': eligible(backlog),
              'authority_verified': False}
    print(json.dumps(result, indent=2))


if __name__ == '__main__':
    main()

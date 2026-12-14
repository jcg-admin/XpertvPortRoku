"""Valida identidad de ejecución y referencias; no concede autoridad."""
import argparse
import json
from pathlib import Path

from jsonschema import Draft202012Validator

ROOT = Path(__file__).resolve().parents[2]
SCHEMA = '.agents/schemas/execution-state.schema.json'
BACKLOG = 'doc/project-management/planning/backlog/'


def load(root, path):
    return json.loads((root / path).read_bytes())


def validate(root, state):
    """Comprueba forma, pertenencia y relación de tarea de refinamiento."""
    schema = load(root, SCHEMA)
    Draft202012Validator(schema).validate(state)
    infra = load(root, BACKLOG + 'coordination-backlog.json')['items']
    product = load(root, BACKLOG + 'product-backlog.json')['items']
    items = {item['id']: item for item in infra + product}
    if len(items) != len(infra) + len(product):
        raise ValueError('Identidades de planificación duplicadas')
    if state['pbi_id'] not in items:
        raise ValueError('PBI no registrado')
    rows = load(root, BACKLOG + 'tasks.json')['items']
    tasks = {item['id']: item for item in rows}
    if len(tasks) != len(rows):
        raise ValueError('Identidades de tarea duplicadas')
    task = tasks.get(state['execution_id'])
    if task or state['pbi_id'].startswith('XPR-PBI-ASIS-'):
        if not task or task['pbi_id'] != state['pbi_id']:
            raise ValueError('Referencia tarea/PBI incompatible')
        item = items[state['pbi_id']]
        worker = item.get('candidate_worker')
        if worker is not None and state['agent_id'] != worker:
            raise ValueError('Agente distinto del registro de refinamiento')
    return {'schema': schema['$id'], 'shape_and_reference': 'PASS',
            'state': state['state'], 'authority_verified': False,
            'acceptance_granted': False}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('state', type=Path)
    args = parser.parse_args()
    print(json.dumps(validate(ROOT, load(args.state.parent, args.state.name)),
                     ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main()

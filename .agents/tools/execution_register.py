"""Comprueba la proyección operativa sin conferir autoridad de ejecución."""
import argparse
import hashlib
import json
from collections import Counter
from pathlib import Path, PurePosixPath

from jsonschema import Draft202012Validator

ROOT = Path(__file__).resolve().parents[2]
REGISTER = 'doc/project-management/planning/backlog/execution-register.json'
PLANNING = 'doc/project-management/planning/backlog/'
SCHEMA = '.agents/schemas/execution-state.schema.json'


def require(condition, message):
    """Rechaza una discrepancia de identidad o relación."""
    if not condition:
        raise ValueError(message)


def checked_file(root, name):
    """Resuelve sólo archivos locales directos y dentro del repositorio."""
    relative = PurePosixPath(name)
    require(not relative.is_absolute() and '..' not in relative.parts
            and '.git' not in relative.parts and relative.as_posix() == name,
            'Invalid evidence path: ' + name)
    path = root / relative
    require(path.resolve() == path and path.is_file(),
            'Missing or indirect evidence: ' + name)
    return path


def load(root, name):
    """Lee un documento JSON de una ruta comprobada."""
    return json.loads(checked_file(root, name).read_bytes())


def identity(path):
    """Identifica tamaño y SHA-256 sin modificar el archivo."""
    raw = path.read_bytes()
    return {'size': len(raw), 'sha256': hashlib.sha256(raw).hexdigest()}


def index_contracts(root, register):
    """Deriva las tareas desde contratos exactos, no desde resúmenes."""
    tasks = {}
    for control, record in register['dispatches'].items():
        path = checked_file(root, record['contract_path'])
        require(identity(path)['sha256'] == record['contract_sha256'],
                'Changed contract: ' + control)
        contract = json.loads(path.read_bytes())
        require(contract['id'] == control and all(
            contract[key] == record[key] for key in
            ('assignment', 'recipient', 'version')),
            'Contract metadata mismatch: ' + control)
        require([task['id'] for task in contract['tasks']] ==
                record['task_ids'], 'Changed contract task population')
        for task in contract['tasks']:
            task_id = task['id']
            require(task_id not in tasks,
                    'Duplicate contract task: ' + task_id)
            tasks[task_id] = (control, contract, task)
    return tasks


def validate_state(root, row, validator):
    """Verifica estado original o proyección y las referencias declaradas."""
    evidence = row['state_evidence']
    original = checked_file(root, evidence['original_path'])
    require(identity(original) == evidence['original_identity'],
            'Changed original state: ' + row['id'])
    original_state = json.loads(original.read_bytes())
    valid = validator.is_valid(original_state)
    require(valid == evidence['original_schema_valid'],
            'Original schema classification changed')
    projection = evidence['projection_path']
    require(bool(projection) != valid, 'Missing or unexpected projection')
    source = checked_file(root, projection) if projection else original
    require(identity(source) == evidence['validated_identity'],
            'Changed validated state')
    state = json.loads(source.read_bytes())
    validator.validate(state)
    require(state['execution_id'] == row['id'] and all(
        state[key] == row[key] for key in ('agent_id', 'pbi_id')),
        'State identity mismatch')
    require(state['state'] == row['observed_status'] and
            state['state'] in {'awaiting_review', 'replanning'},
            'Received state must remain nonterminal and observed')
    require(state['workflow_version'] ==
            evidence['serialized_workflow_version'],
            'Serialized workflow mismatch')
    require(any(evidence['original_path'].startswith(scope)
                for scope in row['write_scope']), 'State outside task scope')
    declared = set(state['evidence_refs'])
    for step in state['steps']:
        declared.update(step['evidence_refs'])
    recorded = evidence['evidence']
    require(len(recorded) == len(declared) and
            {item['reference'] for item in recorded} == declared,
            'Evidence reference population mismatch')
    for item in recorded:
        reference = PurePosixPath(item['reference'])
        require(not reference.is_absolute() and '..' not in reference.parts
                and '.git' not in reference.parts, 'Invalid reference')
        paths = {path for path in (root / reference,
                                  original.parent / reference)
                 if path.is_file() and path.resolve() == path}
        target = checked_file(root, item['path'])
        require(paths == {target}, 'Ambiguous or changed evidence location')
        require(identity(target) == {key: item[key] for key in
                                    ('size', 'sha256')}, 'Changed evidence')
    return len(recorded)


def validate_dependencies(rows):
    """Separa dependencias obligatorias y antecedentes; rechaza ciclos."""
    visited, active = set(), set()

    def visit(task_id):
        """Recorre una dependencia obligatoria sin autorizar su ejecución."""
        require(task_id in rows, 'Unknown dependency: ' + task_id)
        require(task_id not in active, 'Dependency cycle: ' + task_id)
        if task_id in visited:
            return
        active.add(task_id)
        row = rows[task_id]
        require(set(row['prior_evidence_tasks']) <= rows.keys(),
                'Unknown prior evidence task')
        for dependency in row['dependencies']:
            visit(dependency)
        active.remove(task_id)
        visited.add(task_id)

    for task_id in rows:
        visit(task_id)


def validate(root, register):
    """Comprueba cobertura, evidencia y ausencia de autoaceptación."""
    root = root.resolve()
    require(register['authority_granted'] is False,
            'This register cannot grant authority')
    require(register['scope'] == 'candidate_operational_projection',
            'Invalid projection scope')
    contracts = index_contracts(root, register)
    refinement = load(root, PLANNING + 'tasks.json')['items']
    coordinator = {row['id']: row for row in refinement
                   if row['id'].startswith('XPR-TSK-ASIS-C')}
    items = register['tasks']
    rows = {row['id']: row for row in items}
    require(len(rows) == len(items) and set(rows) ==
            set(contracts) | set(coordinator), 'Task population mismatch')
    validator = Draft202012Validator(load(root, SCHEMA))
    references = 0
    for task_id, row in rows.items():
        require(row['acceptance_granted'] is False, 'Unexpected acceptance')
        if task_id in coordinator:
            require(row['agent_id'] == 'XPR-COORD-01' and
                    row['dispatch'] is None and row['state_evidence'] is None,
                    'Invalid coordination projection')
            for key in ('pbi_id', 'title', 'dependencies', 'acceptance'):
                require(row[key] == coordinator[task_id][key],
                        'Changed coordination refinement: ' + task_id)
            continue
        control, contract, task = contracts[task_id]
        require(row['dispatch'] == control and
                row['agent_id'] == contract['recipient'] and
                row['assignment'] == contract['assignment'],
                'Wrong dispatch or ownership: ' + task_id)
        for key in ('pbi_id', 'title', 'dependencies', 'acceptance',
                    'write_scope'):
            require(row[key] == task[key], 'Changed task contract: ' + task_id)
        require(row['prior_evidence_tasks'] ==
                task.get('prior_evidence_tasks', []),
                'Changed prior evidence references')
        if row['state_evidence'] is not None:
            references += validate_state(root, row, validator)
        else:
            require(row['observed_status'] in {'dispatched_not_received',
                                              'execution_incomplete_reported'},
                    'Unsupported task status')
    state_paths = {path.relative_to(root).as_posix()
                   for path in (root / '.agents/workspace').glob(
                       '*/runs/w*-as-is-*/*/execution-state.json')}
    registered_paths = {row['state_evidence']['original_path']
                        for row in items if row['state_evidence']}
    require(registered_paths == state_paths, 'Received state omitted')
    validate_dependencies(rows)
    return {'tasks': len(rows), 'dispatches': len(register['dispatches']),
            'status_counts': dict(Counter(row['observed_status']
                                         for row in items)),
            'evidence_references': references,
            'authority_verified': False, 'acceptance_granted': False}


def main():
    """Verifica el registro candidato y presenta métricas observadas."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('command', choices=['check'])
    parser.parse_args()
    result = validate(ROOT, load(ROOT, REGISTER))
    print(json.dumps(result, ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main()

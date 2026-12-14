"""Preparación de trabajo y contexto de sólo lectura; no concede autoridad."""
import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath

import jsonschema
import planning_control

ROOT = Path(__file__).resolve().parents[2]
PL = 'doc/project-management/planning/'
BACKLOG = PL + 'backlog/product-backlog.json'
SCHEMA = PL + 'schemas/product-refinement.schema.json'
TASKS = PL + 'backlog/tasks.json'
TASK_SCHEMA = PL + 'schemas/task-refinement.schema.json'
RUN = ('.agents/workspace/agent-engineering/runs/'
       'coord-as-is-readiness/')


def require(condition, message):
    if not condition:
        raise ValueError(message)


def load(root, path):
    return json.loads((root / path).read_bytes())


def checked_path(root, name):
    """Rechaza rutas externas o indirectas, incluso en un contexto candidato."""
    path = PurePosixPath(name)
    require(not path.is_absolute() and '..' not in path.parts and
            '.git' not in path.parts and path.as_posix() == name,
            'Ruta de contexto inválida')
    target = root / name
    require(target.resolve() == target and target.is_file(),
            'Ruta de contexto indirecta o ausente: ' + name)
    return target


def reference(root, name):
    raw = checked_path(root, name).read_bytes()
    return {'path': name, 'sha256': hashlib.sha256(raw).hexdigest(),
            'size': len(raw)}


def validate(root, backlog):
    """Valida forma, identidad, relaciones y cobertura contractual."""
    jsonschema.Draft202012Validator(load(root, SCHEMA)).validate(backlog)
    indexed = {x['id']: x for x in backlog['items']}
    require(len(indexed) == len(backlog['items']), 'Identidad duplicada')
    infra = planning_control.validate(load(root, planning_control.BACKLOG))
    require(set(backlog['infrastructure_pbi_refs']) == set(infra),
            'Cobertura de infraestructura distinta')
    require(len(backlog['epics']) == len({x['id'] for x in backlog['epics']}),
            'Epic duplicado')
    epics = {x['id'] for x in backlog['epics']}
    features = {x['id']: x for x in backlog['features']}
    require(len(features) == len(backlog['features']) and
            all(x['epic_id'] in epics for x in features.values()),
            'Feature duplicada o sin Epic')
    authority = load(root, backlog['assignment_reconciliation'])
    units = {(x['worker'], x['assignment'], u)
             for x in authority['contracts'] for u in x['units']}
    actual = [(x['candidate_worker'], x['assignment_ref'], x['unit_ref'])
              for x in indexed.values() if x['unit_ref'] is not None]
    require(set(actual) == units and len(actual) == len(units),
            'Cobertura contractual distinta')
    control = load(root, backlog['source_control'])
    source_ids = {b['id'] for w in control['workers'] for b in w['backlog']}
    require({s for x in indexed.values() for s in x['source_ids']} == source_ids,
            'Cobertura del control anterior distinta')
    views = {v['id'] for v in load(root, RUN + 'architecture-views.json')['views']}
    done, visiting = set(), set()

    def visit(identity):
        require(identity in indexed, 'Dependencia ausente')
        require(identity not in visiting, 'Dependencia cíclica')
        if identity in done:
            return
        visiting.add(identity)
        item = indexed[identity]
        require(item['feature_id'] in features, 'Feature ausente')
        require(set(item['views']) <= views, 'Vista ausente')
        require(item['assignee'] is None and not item['write_scope'] and
                item['authorization'] == 'not_dispatched',
                'El registro de preparación no es una asignación')
        for p in item['context_paths']:
            checked_path(root, p)
        for dep in item['dependencies']:
            visit(dep)
        visiting.remove(identity)
        done.add(identity)
    for identity in indexed:
        visit(identity)
    return indexed


def validate_tasks(root, items, task_data):
    """Valida tareas derivadas y dependencias, sin modificar los PBI."""
    jsonschema.Draft202012Validator(load(root, TASK_SCHEMA)).validate(task_data)
    tasks = {x['id']: x for x in task_data['items']}
    require(len(tasks) == len(task_data['items']), 'Tarea duplicada')
    require({t['pbi_id'] for t in tasks.values()} == set(items),
            'Tareas no cubren los PBI')
    done, visiting = set(), set()

    def visit(identity):
        require(identity in tasks, 'Dependencia de tarea ausente')
        require(identity not in visiting, 'Ciclo de tareas')
        if identity in done:
            return
        visiting.add(identity)
        task = tasks[identity]
        for skill in task['skills']:
            checked_path(root, '.agents/skills/' + skill + '/SKILL.md')
        for dep in task['dependencies']:
            visit(dep)
        visiting.remove(identity)
        done.add(identity)
    for identity in tasks:
        visit(identity)
    return tasks


def view(root, backlog, worker):
    """Vista derivada de refinamiento, sin actividades ejecutables."""
    items = validate(root, backlog)
    tasks = validate_tasks(root, items, load(root, TASKS))
    selected = sorted(x['id'] for x in items.values()
                      if x['candidate_worker'] == worker)
    return {'worker': worker, 'candidate_items': selected,
            'candidate_tasks': sorted(t['id'] for t in tasks.values()
                                      if t['pbi_id'] in selected),
            'ready_tasks': [], 'authority_verified': False,
            'status': 'REFINEMENT_ONLY_NOT_DISPATCHED'}


def context(root, backlog, identity):
    """Genera un contexto de referencia, no una concesión de permisos."""
    items = validate(root, backlog)
    tasks = validate_tasks(root, items, load(root, TASKS))
    task = tasks.get(identity)
    item = items[task['pbi_id'] if task else identity]
    authority = load(root, backlog['assignment_reconciliation'])
    contract = next((x for x in authority['contracts']
                     if x['assignment'] == item['assignment_ref']), None)
    paths = item['context_paths']
    # Carga progresiva: referencias primero; no exportar credenciales ni blobs.
    skills = sorted(str(p.relative_to(root)) for p in
                    (root / '.agents/skills').glob('*/SKILL.md'))
    return {'pbi_id': item['id'], 'task_id': task['id'] if task else None,
            'baseline': backlog['baseline'],
            'status': 'REFINEMENT_ONLY_NOT_DISPATCHED',
            'authority_verified': False, 'ready': False,
            'layers': {
                'authority': {'contract_reference': contract,
                              'common': reference(root, '.agents/context/common.md'),
                              'write_scope': [],
                              'required': ['current_assignment', 'ownership',
                                           'independent_adjudication']},
                'project': [reference(root, PL + 'as-is-documentation.rst'),
                            reference(root, 'doc/architecture/as-is-views.rst')],
                'role': {'candidate': item['candidate_role'],
                         'assigned': None},
                'task': {'reference': identity,
                         'backlog': reference(root, BACKLOG),
                         'tasks': reference(root, TASKS)},
                'skill': {'catalog': [reference(root, p) for p in skills],
                          'selected': task['skills'] if task else [],
                          'loading': 'L0-L4_on_demand'},
                'evidence': [reference(root, p) for p in paths],
                'execution': {'state': 'not_started', 'blockers': item['blockers'],
                              'dependencies': task['dependencies'] if task else item['dependencies'],
                              'past_steps': [], 'replanning_records': [],
                              'completion': None}}}


def check(root):
    backlog = load(root, BACKLOG)
    items = validate(root, backlog)
    tasks = validate_tasks(root, items, load(root, TASKS))
    method = load(root, RUN + 'methodology-reconciliation.json')
    require(reference(root, method['source'])['sha256'] == method['source_sha256'],
            'Fuente metodológica alterada')
    infra = planning_control.validate(load(root, planning_control.BACKLOG))
    require(all(x['id'] in infra[x['pbi_id']]['source_ids']
                for x in method['activities']), 'Relación AIE-PBI distinta')
    require({x['id'] for x in method['activities']} ==
            {f'AIE-{i:02}' for i in range(1, 25)} and
            len(method['activities']) == 24, 'Cobertura AIE distinta')
    return {'items': len(items), 'tasks': len(tasks), 'contract_units': sum(x['unit_ref'] is not None
            for x in items.values()), 'aie': len(method['activities']),
            'ready_tasks': [], 'authority_verified': False,
            'worker_views': [view(root, backlog, f'XPR-WORKER-{i:02}')
                             for i in range(1, 4)]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest='command', required=True)
    sub.add_parser('check')
    v = sub.add_parser('view')
    v.add_argument('worker')
    c = sub.add_parser('context')
    c.add_argument('pbi_id')
    args = parser.parse_args()
    backlog = load(ROOT, BACKLOG)
    result = (check(ROOT) if args.command == 'check' else
              view(ROOT, backlog, args.worker) if args.command == 'view' else
              context(ROOT, backlog, args.pbi_id))
    print(json.dumps(result, ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main()

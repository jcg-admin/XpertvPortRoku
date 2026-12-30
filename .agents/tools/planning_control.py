"""Verificación local de planificación candidata; no otorga autoridad."""
import argparse
import json
import sys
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


def _unique_json_object(pairs):
    """Rechaza campos duplicados antes de interpretar candidatos."""
    result = {}
    for key, value in pairs:
        require(key not in result, "Duplicate candidate JSON field")
        result[key] = value
    return result


def check_successor_candidates(root, source):
    """Valida candidatos explícitos contra el índice comprometido, sin adjudicar."""
    import project_management_reconciliation as audit
    from project_management_semantic_review import (
        _candidate_git, validate_successor_candidates,
    )

    candidates = json.load(source, object_pairs_hook=_unique_json_object)
    head = _candidate_git(root, "rev-parse", "HEAD").decode().strip()
    top = _candidate_git(root, "rev-parse", "--show-toplevel").decode().strip()
    require(Path(top).resolve() == root.resolve(), "Candidate audit repository mismatch")

    def clean():
        entries = _candidate_git(root, "ls-files", "-v", "-z").split(b"\0")
        require(not any(entry[:1] == b"S" or entry[:1].islower()
                        for entry in entries if entry),
                "Candidate audit rejects hidden tracked index flags")
        try:
            # Comparar cada frontera por separado: MM puede coincidir con HEAD.
            _candidate_git(root, "diff", "--cached", "--quiet", "--no-ext-diff",
                           "--no-textconv", head, "--")
            _candidate_git(root, "diff", "--quiet", "--no-ext-diff", "--no-textconv", "--")
        except ValueError as exc:
            raise ValueError("Candidate audit requires clean tracked content") from exc
        require(_candidate_git(root, "rev-parse", "HEAD").decode().strip() == head,
                "Candidate audit checkout changed")

    clean()
    index = json.loads(_candidate_git(root, "show", f"{head}:{audit.INDEX}"),
                       object_pairs_hook=_unique_json_object)
    units = audit.index_unique(index["units"])
    verified = validate_successor_candidates(root, units, candidates, head=head)
    clean()
    return {"candidate_identity_verified": verified}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('command', choices=['check', 'eligible',
                                            'check-successor-candidates'])
    args = parser.parse_args()
    if args.command == "check-successor-candidates":
        try:
            result = check_successor_candidates(ROOT, sys.stdin)
        except (ValueError, KeyError, TypeError) as exc:
            parser.error(str(exc))
        print(json.dumps(result, indent=2))
        return
    backlog = json.loads((ROOT / BACKLOG).read_text())
    indexed = validate(backlog)
    result = {'items': len(indexed), 'source_ids': len(EXPECTED),
              'eligible_by_declared_state': eligible(backlog),
              'authority_verified': False}
    print(json.dumps(result, indent=2))


if __name__ == '__main__':
    main()

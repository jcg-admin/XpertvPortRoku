"""Índice local de conocimiento con identidades persistentes y blobs Git."""
import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import subprocess
import unicodedata

ROOT = Path(__file__).resolve().parents[1]
REGISTRY = 'research/knowledge/registry.json'
INDEX = 'research/knowledge/index.json'
RECORDS = 'research/runs/coord-modular-knowledge/register-source.json'
STATUS_VIEW = 'doc/project-management/registers/status-view.rst'
STATE_VALUES = {
    'authorization': {'proposed', 'prior_operational', 'authorized',
                      'rejected', 'not_applicable', 'unknown'},
    'implementation': {'planned', 'materialized', 'blocked', 'monitoring',
                       'unknown'},
    'qualification': {'unverified', 'documented', 'reported', 'partial',
                      'verified_local', 'unknown'},
    'validity': {'historical', 'current', 'candidate', 'mixed_unreviewed',
                 'superseded'},
    'availability': {'available', 'partial', 'unavailable', 'unknown'},
}
DEFAULT_STATES = dict(authorization='unknown', implementation='materialized',
                      qualification='unknown', validity='mixed_unreviewed',
                      availability='available')


def require(condition, message):
    if not condition:
        raise ValueError(message)


def git(root, *args):
    return subprocess.check_output(['git', '-C', str(root), *args])


def sha(data):
    return hashlib.sha256(data).hexdigest()


def path_ok(path):
    p = PurePosixPath(path)
    return (not p.is_absolute() and '..' not in p.parts and '.git' not in p.parts
            and p.as_posix() == path and '\\' not in path and path != '.')


def blob(root, revision, path):
    require(re.fullmatch('[0-9a-f]{40}', revision), 'Revisión no congelada')
    require(path_ok(path), 'Ruta inválida: ' + path)
    return git(root, 'cat-file', 'blob', revision + ':' + path)


def files(root, revision):
    return sorted(p.decode() for p in git(root, 'ls-tree', '-rz', '--name-only',
                  revision, 'doc').split(b'\0') if p.endswith(b'.rst'))


def json_bytes(data):
    return (json.dumps(data, ensure_ascii=False, indent=2) + '\n').encode()


def headings(lines):
    result = []
    for i in range(len(lines) - 1):
        name = lines[i].rstrip()
        rule = lines[i + 1].strip()
        if (name and not name[0].isspace() and not name.startswith('..')
                and rule and re.fullmatch(r'([=\-~^"`+*#])\1{2,}', rule)
                and len(rule) >= len(name) and not re.fullmatch(
                    r'[=\-~^"`+*#]+', name)):
            start = i
            if i and lines[i - 1].strip() == rule:
                start -= 1
            # Una etiqueta adyacente pertenece a la sección que identifica.
            j = start - 1
            while j >= 0 and not lines[j].strip():
                j -= 1
            if j >= 0 and re.fullmatch(r'\.\. _[^:]+:\s*', lines[j]):
                start = j
            result.append((start, name))
    return result


def segments(raw):
    lines = [line.decode('utf-8') for line in raw.splitlines(keepends=True)]
    require(bool(lines), 'Documento vacío')
    h = headings(lines)
    title = h[0][1] if h else 'Documento sin encabezado reconocido'
    # Cortes conservadores por secciones; una sección extensa queda íntegra.
    boundaries = [(0, title)]
    if len(lines) > 100:
        for start, name in h[1:]:
            if start > boundaries[-1][0]:
                boundaries.append((start, name))
    return [(start + 1, boundaries[i + 1][0] if i + 1 < len(boundaries)
             else len(lines), name)
            for i, (start, name) in enumerate(boundaries)]


def initial_registry(root, revision):
    require(re.fullmatch('[0-9a-f]{40}', revision), 'Revisión no congelada')
    records = json.loads(blob(root, revision, RECORDS))['records']
    by_path = {r['path']: r for r in records}
    docs = []
    next_unit = 1
    for i, path in enumerate(files(root, revision), 1):
        raw = blob(root, revision, path)
        units = []
        for first, last, heading in segments(raw):
            units.append(dict(id=f'XPR-KU-{next_unit:05}', first=first,
                              last=last, heading=heading))
            next_unit += 1
        docs.append(dict(id=f'XPR-DOC-{i:04}', path=path,
                         title=units[0]['heading'], units=units,
                         management_id=by_path.get(path, {}).get('id')))
    return dict(schema_version='1.0.0', source_revision=revision,
                next_document_id=len(docs) + 1, next_unit_id=next_unit,
                documents=docs)


def validate_states(states):
    require(set(states) == set(STATE_VALUES), 'Dimensiones de estado distintas')
    for dim, value in states.items():
        require(value in STATE_VALUES[dim], f'Estado inválido: {dim}={value}')


def validate_records(records):
    ids = {r['id']: r for r in records}
    require(len(ids) == len(records), 'Registro de gestión duplicado')
    require(len({r['path'] for r in records}) == len(records),
            'Ruta de registro duplicada')
    aliases = [alias for r in records for alias in r.get('aliases', [])]
    require(len(aliases) == len(set(aliases)) and not set(aliases) & set(ids),
            'Alias duplicado o ambiguo')
    types = {'lesson': 'LL', 'application': 'LA', 'issue': 'ISS',
             'risk': 'RSK', 'assumption': 'ASM', 'decision': 'DEC',
             'change': 'CHG', 'action': 'ACT'}
    for r in records:
        require(r['kind'] in types, 'Tipo de registro inválido')
        require(re.fullmatch('XPR-' + types[r['kind']] + r'-[0-9]{4}', r['id']),
                'Identidad de gestión inválida')
        validate_states(r['states'])
        relations = r['relations']
        require(len({(x['type'], x['target']) for x in relations}) == len(relations),
                'Relación duplicada')
        for link in relations:
            target = ids.get(link['target'])
            require(target is not None and target != r, 'Relación sin destino')
            require((link['type'] == 'APPLIES' and r['kind'] == 'application'
                     and target['kind'] == 'lesson') or
                    (link['type'] == 'ADDRESSES' and r['kind'] == 'action'
                     and target['kind'] == 'issue'), 'Relación incompatible')
        if r['kind'] == 'application':
            require(len(relations) == 1 and relations[0]['type'] == 'APPLIES',
                    'Aplicación sin lección única')
    return ids


def render_status(records):
    validate_records(records)
    out = [".. _xpr-management-status-view:", "", "===========================",
           "Vista de estados de gestión", "===========================", "",
           ":Estado: vista generada; no autoriza ni modifica los registros.", "",
           "Datos: ``research/runs/coord-modular-knowledge/register-source.json``.",
           "Las dimensiones se interpretan según :doc:`/knowledge-base/methodology/state-model`.",
           "", ".. list-table::", "   :header-rows: 1", "   :widths: auto", "",
           "   * - Registro", "     - Autorización", "     - Implementación",
           "     - Cualificación", "     - Vigencia", "     - Disponibilidad"]
    for r in records:
        target = '/' + r['path'].removeprefix('doc/').removesuffix('.rst')
        out.append(f"   * - :doc:`{r['id']} <{target}>`")
        out.extend('     - ' + r['states'][k] for k in STATE_VALUES)
    return ('\n'.join(out) + '\n').encode()


def role(path, mid):
    if mid:
        return 'management_record'
    if path in (STATUS_VIEW, 'doc/engineering/document-disposition.rst',
                'doc/engineering/document-transition.rst'):
        return 'generated_view'
    if path.endswith('/index.rst'):
        return 'navigation'
    return 'narrative'


def build(root, registry):
    revision = registry['source_revision']
    docs = registry['documents']
    records = json.loads(blob(root, revision, RECORDS))['records']
    management = validate_records(records)
    require(blob(root, revision, STATUS_VIEW) == render_status(records),
            'Vista de estados desactualizada')
    require(len({d['path'] for d in docs}) == len(docs), 'Ruta duplicada')
    require(len({d['id'] for d in docs}) == len(docs), 'Documento duplicado')
    require(set(d['path'] for d in docs) == set(files(root, revision)),
            'Población RST distinta')
    all_units = []
    documents = []
    for d in docs:
        require(re.fullmatch(r'XPR-DOC-[0-9]{4}', d['id']), 'ID documental inválido')
        version = d.get('version', '1.0.0')
        require(re.fullmatch(r'[0-9]+\.[0-9]+\.[0-9]+', version), 'Versión documental inválida')
        raw = blob(root, revision, d['path'])
        lines = raw.splitlines(keepends=True)
        units = d['units']
        require(bool(units), 'Documento sin unidades')
        require(units[0]['first'] == 1 and units[-1]['last'] == len(lines),
                'Cobertura incompleta')
        mid = d['management_id']
        expected = [r['id'] for r in records if r['path'] == d['path']]
        require(expected == ([mid] if mid else []), 'Registro de gestión distinto')
        states = management[mid]['states'] if mid else DEFAULT_STATES
        last = 0
        for u in units:
            require(re.fullmatch(r'XPR-KU-[0-9]{5}', u['id']), 'ID de unidad inválido')
            require(u['first'] == last + 1 and u['first'] <= u['last'] <= len(lines),
                    'Intervalo superpuesto o ausente')
            require(bool(u['heading'].strip()), 'Encabezado vacío')
            part = b''.join(lines[u['first'] - 1:u['last']])
            labels = re.findall(r'^\.\. _([^:]+):\s*$', part.decode(), re.M)
            all_units.append(dict(**u, document_id=d['id'], path=d['path'],
                                  source_revision=revision, document_version=version,
                                  document_sha256=sha(raw), sha256=sha(part),
                                  size_bytes=len(part), labels=labels,
                                  states=states, management_id=mid,
                                  role=role(d['path'], mid),
                                  structural_candidate=True,
                                  needs_refinement=u['last']-u['first']+1 > 100))
            last = u['last']
        documents.append(dict(id=d['id'], path=d['path'], title=d['title'],
                              version=version,
                              sha256=sha(raw), size_bytes=len(raw),
                              units=[u['id'] for u in units], management_id=mid,
                              states=states, role=role(d['path'], mid)))
    require(len({u['id'] for u in all_units}) == len(all_units), 'Unidad duplicada')
    require(registry['next_unit_id'] > max(int(u['id'].split('-')[-1]) for u in all_units),
            'Contador de unidad reutilizado')
    require(registry['next_document_id'] > max(int(d['id'].split('-')[-1]) for d in docs),
            'Contador documental reutilizado')
    enriched = []
    for r in records:
        e = blob(root, revision, r['evidence_path'])
        d = next(d for d in documents if d['path'] == r['path'])
        enriched.append(dict(**r, document_id=d['id'],
                             evidence=dict(revision=revision, path=r['evidence_path'],
                                           sha256=sha(e), size_bytes=len(e))))
    return dict(schema_version='1.0.0', source_revision=revision,
                documents=documents, units=all_units, management_records=enriched,
                limitations=['Segmentación estructural inicial; requiere revisión semántica.',
                             'Búsqueda léxica local, no RAG vectorial ni aprobación.'])


def extract(root, unit):
    raw = blob(root, unit['source_revision'], unit['path'])
    require(sha(raw) == unit['document_sha256'], 'Documento alterado')
    part = b''.join(raw.splitlines(keepends=True)[unit['first']-1:unit['last']])
    require(sha(part) == unit['sha256'], 'Unidad alterada')
    return part.decode('utf-8')


def context(root, index, identity):
    records = {r['id']: r for r in index['management_records']}
    docs = {d['id']: d for d in index['documents']}
    units = {u['id']: u for u in index['units']}
    identity = next((r['id'] for r in records.values()
                     if identity in r.get('aliases', [])), identity)
    requested = identity
    if identity in records:
        identity = records[identity]['document_id']
    if identity in docs:
        # Una consulta por documento devuelve sus localizadores, no todo el texto.
        return dict(document=docs[identity],
                    units=[{k: units[u][k] for k in ('id', 'heading', 'first', 'last')}
                           for u in docs[identity]['units']],
                    management=records.get(docs[identity]['management_id']),
                    related_records=[r for r in records.values()
                                     if any(link['target'] == requested
                                            for link in r['relations'])] +
                    [records[link['target']] for link in
                     records.get(requested, {}).get('relations', [])])
    require(identity in units, 'Identidad desconocida')
    u = units[identity]
    d = docs[u['document_id']]
    pos = d['units'].index(identity)
    related = records.get(u['management_id'])
    return dict(unit=u, text=extract(root, u), document=d,
                previous=d['units'][pos-1] if pos else None,
                next=d['units'][pos+1] if pos+1 < len(d['units']) else None,
                management=related,
                related_records=[records[r['target']] for r in related['relations']]
                if related else [])


def words(text):
    normalized = unicodedata.normalize('NFKD', text.casefold())
    normalized = ''.join(c for c in normalized if not unicodedata.combining(c))
    return set(re.findall(r'[a-z0-9]+', normalized))


def search(root, index, query, limit=10):
    tokens = words(query)
    require(bool(tokens), 'Consulta vacía')
    require(1 <= limit <= 100, 'Límite de búsqueda inválido')
    results = []
    for u in index['units']:
        text = extract(root, u)
        heading = words(u['heading'] + ' ' + u['path'])
        match = tokens & words(text)
        score = 3 * len(tokens & heading) + len(match)
        if u['role'] in {'navigation', 'generated_view'}:
            score = score // 2
        if score:
            results.append((score, u['id'], {k: u[k] for k in
                            ('id', 'heading', 'path', 'first', 'last', 'states',
                             'source_revision', 'sha256', 'role')}))
    return [dict(score=s, **r) for s, _, r in
            sorted(results, key=lambda t: (-t[0], t[1]))[:limit]]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest='command', required=True)
    init = sub.add_parser('init')
    init.add_argument('revision')
    sub.add_parser('render-status')
    sub.add_parser('build')
    sub.add_parser('check')
    get = sub.add_parser('get')
    get.add_argument('identity')
    find = sub.add_parser('search')
    find.add_argument('query')
    find.add_argument('--limit', type=int, default=10)
    args = parser.parse_args()
    registry = ROOT / REGISTRY
    index = ROOT / INDEX
    if args.command == 'init':
        require(not registry.exists() and not index.exists(),
                'No reinicializar identidades persistentes')
        registry.parent.mkdir(parents=True, exist_ok=True)
        registry.write_bytes(json_bytes(initial_registry(ROOT, args.revision)))
    elif args.command == 'render-status':
        records = json.loads((ROOT/RECORDS).read_bytes())['records']
        (ROOT/STATUS_VIEW).write_bytes(render_status(records))
    elif args.command in {'build', 'check'}:
        r = json.loads(registry.read_bytes())
        data = build(ROOT, r)
        raw = json_bytes(data)
        if args.command == 'build':
            index.write_bytes(raw)
        else:
            require(index.read_bytes() == raw, 'Índice desactualizado o alterado')
            require(set(files(ROOT, r['source_revision'])) ==
                    set(files(ROOT, git(ROOT, 'rev-parse', 'HEAD').decode().strip())),
                    'Nuevos documentos sin identidad')
            for d in data['documents']:
                require((ROOT/d['path']).is_file() and
                        sha((ROOT/d['path']).read_bytes()) == d['sha256'],
                        'Edición sin reconciliar: ' + d['path'])
        print(json.dumps(dict(documents=len(data['documents']), units=len(data['units']),
                              management=len(data['management_records']),
                              long_units=sum(u['needs_refinement'] for u in data['units']),
                              source_revision=data['source_revision']), indent=2))
    else:
        data = json.loads(index.read_bytes())
        require(json_bytes(build(ROOT, json.loads(registry.read_bytes()))) ==
                index.read_bytes(), 'Índice alterado')
        result = (context(ROOT, data, args.identity) if args.command == 'get'
                  else search(ROOT, data, args.query, args.limit))
        print(json.dumps(result, ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main()

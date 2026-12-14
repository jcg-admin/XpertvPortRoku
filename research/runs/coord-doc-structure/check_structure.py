"""Comprueba el primer lote sin autorizar la evolución de BLD07."""
import csv
import hashlib
import json
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
HERE = Path(__file__).resolve().parent
BASE = 'fd0c16cbd510fd4fbcc803f919a1f94f6ab01fd1'
AREAS = ('analysis', 'architecture', 'business', 'engineering',
         'knowledge-base', 'product', 'project-management', 'quality',
         'requirements', 'standards')
CHANGED = {'doc/index.rst', 'doc/conf.py', 'doc/engineering/index.rst',
           'doc/engineering/documentation-strategy.rst',
           'doc/project_manager/index.rst',
           'doc/project_manager/dashboard.rst'}
VIEW = 'doc/engineering/document-transition.csv'


def git(*args):
    return subprocess.check_output(['git', *args], cwd=ROOT)


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def validate_move(raw, record, destination, source_exists):
    assert not source_exists, record['source']
    assert raw == destination, record['target']
    assert len(raw) == record['size'] and sha(raw) == record['sha256']


def validate_plantuml(raw):
    assert raw.count('@startuml') == raw.count('@enduml') == 1
    assert raw.strip().startswith('@startuml')
    assert raw.strip().endswith('@enduml')


def validate(root=ROOT, output=None):
    transition = json.loads((HERE/'structure-transition.json').read_text())
    assert transition['base'] == BASE
    base = set(git('ls-tree', '-r', '--name-only', BASE, 'doc').decode().splitlines())
    current = {p.relative_to(root).as_posix() for p in (root/'doc').rglob('*')
               if p.is_file() and '_build' not in p.parts and p.as_posix() != (root/VIEW).as_posix()}
    moves = {r['source']:r for r in transition['moves']}
    assert len(moves) == len({r['target'] for r in moves.values()}) == 3
    prior = {x['path'] for p in git('ls-tree', '-r', '--name-only', BASE,
             '.agents/workspace').decode().splitlines() if p.endswith('/manifest.json')
             for x in json.loads(git('show', BASE+':'+p))['artifacts']}
    assert not (set(moves) & prior), 'Un traslado afecta una ruta BLD07'
    rows = []
    for path in sorted(base):
        raw = git('show', BASE+':'+path)
        dest = moves[path]['target'] if path in moves else path
        actual = (root/dest).read_bytes()
        if path in moves:
            validate_move(raw, moves[path], actual, (root/path).exists())
            action = 'MOVE_VERIFIED'
        elif raw != actual:
            assert path in CHANGED, path
            action = 'UPDATE_CANDIDATE'
        else:
            action = 'PRESERVE'
        rows.append([path, dest, action, sha(raw), sha(actual)])
    assert {r[0] for r in rows if r[2]=='UPDATE_CANDIDATE'} == CHANGED
    additions = current - (base-set(moves)) - {r['target'] for r in moves.values()}
    expected = set(transition['new_rst']) | set(transition['diagram_sources']) | {'doc/Makefile','doc/make.bat'}
    assert additions == expected, (additions-expected,expected-additions)
    for p in sorted(additions):
        data = (root/p).read_bytes()
        assert data.strip(), p
        rows.append(['',p,'ADD_CANDIDATE','',sha(data)])
    rst = sorted(p for p in current if p.endswith('.rst'))
    labels = {}
    for p in rst:
        content = (root/p).read_text()
        for label in re.findall(r'^\.\. _([^:]+):\s*$',content,re.M):
            assert label not in labels, (label,p,labels.get(label))
            labels[label] = p
    for p in transition['new_rst']:
        text = (root/p).read_text()
        assert ':Estado:' in text and len(text.strip()) > 200, p
    for p in transition['diagram_sources']:
        validate_plantuml((root/p).read_text())
        assert not (root/p).with_suffix('.svg').exists(), p
        assert any(Path(p).name in (root/r).read_text() for r in rst), p
    assert all((root/'doc'/a/'index.rst').is_file() for a in AREAS)
    rootindex=(root/'doc/index.rst').read_text()
    assert all('   '+a+'/index\n' in rootindex for a in AREAS)
    if output:
        with output.open('w',encoding='utf8',newline='') as f:
            writer=csv.writer(f,lineterminator='\n')
            writer.writerow(['previous_path','current_path','effective_disposition',
                             'previous_sha256','current_sha256'])
            writer.writerows(rows)
    return {'previous_files':len(base),'current_files_excluding_generated_view':len(current),
            'moves':len(moves),'updates':len(CHANGED),'preserved':len(base)-len(moves)-len(CHANGED),
            'new_rst':len(transition['new_rst']),'new_plantuml_sources':len(transition['diagram_sources']),
            'rst':len(rst),'areas':len(AREAS),'unique_labels':len(labels),
            'added_files_excluding_generated_view':len(additions),
            'generated_view_self_exclusion':VIEW,'render':'not_executed'}


if __name__ == '__main__':
    import argparse
    import tempfile
    parser=argparse.ArgumentParser()
    parser.add_argument('--generate',action='store_true')
    args=parser.parse_args()
    if args.generate:
        result=validate(output=ROOT/VIEW)
    else:
        with tempfile.TemporaryDirectory() as tmp:
            path=Path(tmp)/'transition.csv'
            result=validate(output=path)
            assert path.read_bytes()==(ROOT/VIEW).read_bytes(), 'Vista desactualizada'
    print(json.dumps(result,ensure_ascii=False,indent=2))

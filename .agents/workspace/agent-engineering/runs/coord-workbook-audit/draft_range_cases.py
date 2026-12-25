"""Indexa evidencia congelada; no ejecuta pruebas ni modifica fuentes."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys

root, output = map(Path, sys.argv[1:])
def git(*args):
    return subprocess.check_output(['git', '-C', root, *args])

base = git('rev-parse','54fca08').decode().strip()
tree = git('ls-tree','-r','--name-only',base).decode().splitlines()
pairs = {}
for path in tree:
    if not path.endswith(('/roku-range-red.json','/roku-range-green.json')):
        continue
    raw = git('show',f'{base}:{path}')
    rows = json.loads(raw)
    if not isinstance(rows,list) or not any(isinstance(r,dict) and r.get('id')=='range-contradictory-total' for r in rows):
        continue
    family, leaf = path.rsplit('/',1)
    phase = leaf.removeprefix('roku-range-').removesuffix('.json')
    pairs.setdefault(family,{})[phase]=(path,raw,rows)
assert len(pairs)==1, pairs.keys()
family, evidence = next(iter(pairs.items()))
rows = {}
phases = {}
for phase,(path,raw,cases) in evidence.items():
    assert len(cases)==20 and len({x['id'] for x in cases})==20
    phases[phase]={'evidence':path,'sha256':hashlib.sha256(raw).hexdigest(),
                   'pass':sum(x['result']=='PASS' for x in cases),
                   'fail':sum(x['result']=='FAIL' for x in cases)}
    for i,row in enumerate(cases):
        label=row['id']
        case=rows.setdefault(label,{'case_id':label,'classification':'historical_overlap' if label.startswith('H') else 'directed_range_case','acceptance_scope':'bounded_source_with_doubles'})
        case[phase]={'locator':f'{path}#/{i}','result':row['result'],
                     'expected_accepted':row['expectedAccepted'],'observed_accepted':row['accepted'],
                     'total':row['total'],'visible_header_keys':row['headerKeys']}
assert set(phases)=={'red','green'} and len(rows)==20
assert phases['red']['pass']==17 and phases['green']['pass']==20
assert sum(r['classification']=='historical_overlap' for r in rows.values())==13
assert all({'red','green'} <= r.keys() for r in rows.values())
result={'custody_revision':base,'campaign':family,'profile':'Roku local brs 0.45.0 con dobles',
        'selection':'directed_not_additive','denominator':20,'historical_overlap':13,'directed_cases':7,
        'count_toward_roku_362':False,'native_execution':False,'product_acceptance':False,
        'authority':'REC-04; doc/requirements/functional-requirements.rst. Solo criterio acotado, no aceptación.',
        'phases':phases,'cases':list(rows.values())}
output.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')

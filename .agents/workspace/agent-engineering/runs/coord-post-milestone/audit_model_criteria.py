import ast,hashlib,json,re,subprocess,sys
from collections import Counter
from pathlib import Path
base='172e43896b889b5833700216458be55353272f9f'
root=Path(sys.argv[1])
def git(rev,path):
    return subprocess.check_output(['git','-C',root,'show',f'{rev}:{path}'])
def digest(blob):
    return hashlib.sha256(blob).hexdigest()
milestone='.agents/workspace/agent-engineering/runs/coord-operational-milestone/roku-models'
results={}
for family,task in [('hls-characterization','R01-04'),('resource-lifecycle','R03-04')]:
    task='XPR-TSK-ASIS-'+task
    path=f'.agents/workspace/{family}/runs/w01-as-is-0003/{task}'
    evidence=json.loads(git(base,path+'/evidence.json'))
    replay=json.loads(git(base,f'{milestone}/{task}.replay.json'))
    existing=json.loads(git(base,path+'/test-results.json'))
    assert replay['results']==existing['results']
    sources={}; cases=json.loads(git(base,path+'/fixtures.json'))['cases']
    namespace={'__name__':'criterion_audit'}
    source=git(base,path+'/test_oracles.py')
    exec(compile(source,path+'/test_oracles.py','exec'),namespace)
    observe=namespace['observe']
    for kind,filename in [('fixtures','fixtures.json'),('model','test_oracles.py')]:
        sources[kind]=digest(git(base,path+'/'+filename))
        assert sources[kind]==evidence['preexecution'][kind+'_sha256']
    run={c['id']:c for c in replay['results']}
    assert all(c['verdict'] in ('PASS_MODEL','NEGATIVE_REJECTED') for c in run.values())
    assert all(observe(c['input'])==run[c['id']]['observed'] for c in cases)
    negatives={}
    for c in cases:
        if not c.get('negative'): continue
        expected=c['expected']
        observed=observe(c['input'])
        assert expected.keys()==observed.keys() and expected!=observed
        d=dict(c['input']); d.pop('bad')
        reference=observe(d)
        corrected=None
        if task.endswith('R03-04'):
            corrected={'delivered': reference['delivered']} if 'delivered' in expected else {'confirmed': any(v[1] for v in reference['closes'].values())}
        else:
            d['left']=dict(d['left'],provenance='instance-A')
            d['right']=dict(d['right'],provenance='instance-A' if 'time' in c['id'] else 'instance-B')
            corrected={'identity':observe(d)['identity']}
        assert corrected==expected
        negatives[c['id']]={'observed':observed,'expected':expected,'corrected_projection':corrected}
    result={'scope':'MODEL_ORACLE_ONLY','hashes':sources,'counts':dict(Counter(c['verdict'] for c in run.values())),'negative_controls':negatives,'independent_replay_python':replay['python'],'exact_case_rows_match':True}
    if task.endswith('R01-04'):
        history=next(x for x in evidence['historical_evidence'] if x['id']=='HLS-EPOCH')
        blob=git(history['revision'],history['path'])
        assert digest(blob)==history['sha256'] and len(blob)==history['bytes']
        pairs={}
        for side,seconds,value in re.findall(r'^(atraso|reinicio) (\d+) s (.*)$',blob.decode(),re.M):
            pairs.setdefault(int(seconds),{})[side]=ast.literal_eval(value)
        assert len(pairs)==6 and sum(p['atraso']==p['reinicio'] for p in pairs.values())==5
        assert evidence['extra']['historical_pairs']==[{'logical_seconds':t,'delay':repr(p['atraso']),'restart':repr(p['reinicio']),'equal':p['atraso']==p['reinicio']} for t,p in sorted(pairs.items())]
        # Los 24 agregados históricos no verificaban explícitamente los resultados unknown/same para cada combinación.
        from itertools import product
        compare=namespace['compare']
        totals=Counter()
        spec=next(c['input'] for c in cases if c['input'].get('property'))
        for window,t,local in product(spec['windows'],spec['times'],spec['locals']):
            for lp,rp,answer in [(None,None,'unknown'),('A',None,'unknown'),(None,'B','unknown'),('A','A','same'),('A','B','different')]:
                a={'window':window,'time':t,'local':local,'provenance':lp}
                b={'window':window,'time':t,'local':local+'-other','provenance':rp}
                f=compare(a,b); assert f=={'same_projection':True,'identity':answer}
                g=compare(b,a); assert g==f
                totals[answer]+=2
        result.update(historical_pairs=6,historical_equal_projections=5,historical_harness_executed=False,extended_property_checks=dict(totals))
    results[task]=result
print(json.dumps({'base':base,'audit_python':sys.version.split()[0],'tasks':results},indent=2))

"""Coteja solo blobs Git y ejecuta los oráculos de modelo en un laboratorio."""
import ast
from collections import Counter
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys

BASE = 'ffe20d5'
RECORD = 'doc/project-management/planning/backlog/execution-register.json'
FAMILIES = {'R01-04':'hls-characterization','R02-04':'connection-lifecycle',
            'R03-04':'resource-lifecycle'}

def sha(blob):
    return hashlib.sha256(blob).hexdigest()

def git(root, *args):
    return subprocess.check_output(['git', '-C', root, *args])

def verify_blob(root, revision, path, identity):
    observed = git(root,'show',f'{revision}:{path}')
    assert len(observed)==identity['size'], path
    assert sha(observed)==identity['sha256'], path
    return observed

def objects(data):
    if isinstance(data, dict):
        yield data
        for value in data.values():
            yield from objects(value)
    elif isinstance(data, list):
        for value in data:
            yield from objects(value)

def historical_hls(root,evidence):
    item=next(k for k in evidence['historical_evidence'] if k['id']=='HLS-EPOCH')
    blob=verify_blob(root,item['revision'],item['path'],dict(size=item['bytes'],sha256=item['sha256']))
    pairs={}
    for side,t,s in re.findall(r'^(atraso|reinicio) (\d+) s (.*)$',blob.decode(),re.M):
        pairs.setdefault(int(t),{})[side]=ast.literal_eval(s)
    assert sorted(pairs)==[0,5,10,15,20,25]
    computed=[dict(logical_seconds=t,delay=repr(p['atraso']),restart=repr(p['reinicio']),
                   equal=p['atraso']==p['reinicio']) for t,p in sorted(pairs.items())]
    assert computed==evidence['extra']['historical_pairs']
    return dict(revision=item['revision'],path=item['path'],sha256=item['sha256'],
                pairs=computed,historical_runner_executed=False)

def bridge_source_comparison(root, evidence):
    results = {}
    for item in evidence['source_localizers'].values():
        source = git(root, 'cat-file', 'blob', item['blob'])
        prior_blob = git(root, 'rev-parse', f"{item['previous_localizer_revision']}:{item['path']}").decode().strip()
        assert prior_blob == item['blob']
        assert sha(source) == item['source_sha256']
        start, end = item['lines']
        excerpt = b''.join(source.splitlines(keepends=True)[start-1:end])
        assert sha(excerpt) == item['routine_sha256']
        assert item['symbol'].encode() in excerpt.splitlines()[0]
        present = subprocess.run(['git','-C',root,'cat-file','-e',item['source_revision']],
                                 capture_output=True,check=False).returncode == 0
        results[item['symbol']] = dict(path=item['path'],lines=item['lines'],
                                       blob=item['blob'],sha256=sha(excerpt),
                                       authenticated_tree=item['previous_localizer_revision'],
                                       private_source_revision=item['source_revision'],
                                       private_source_present=present)
    assert len(results) == 11
    return results

def summary(data):
    return dict(Counter(c['verdict'] for c in data['results']))

def run_one(root, out, revision, record):
    task_id=record['id']
    suffix=task_id.rsplit('ASIS-',1)[1]
    folder=out/suffix
    folder.mkdir(parents=True,exist_ok=True)
    state_evidence=record['state_evidence']
    hashes={}
    files={}
    for item in state_evidence['evidence']:
        path=item['path']
        name=Path(path).name
        files[name]=verify_blob(root,revision,path,item)
        hashes[path]=item['sha256']
    path=state_evidence['original_path']
    state=verify_blob(root,revision,path,state_evidence['original_identity'])
    hashes[path]=sha(state)
    assert json.loads(state)['state']=='awaiting_review' and not record['acceptance_granted']
    for name in ('test_oracles.py','fixtures.json'):
        (folder/name).write_bytes(files[name])
    evidence=json.loads(files['evidence.json'])
    assert evidence['preexecution']['fixtures_sha256']==sha(files['fixtures.json'])
    assert evidence['preexecution']['model_sha256']==sha(files['test_oracles.py'])
    run=subprocess.run([sys.executable,'-I','-B','test_oracles.py'],cwd=folder,
                       capture_output=True,timeout=8,check=False)
    (folder/'stdout.json').write_bytes(run.stdout)
    (folder/'stderr.log').write_bytes(run.stderr)
    (folder/'exit.txt').write_text(f'{run.returncode}\n')
    assert run.returncode==0,run.stderr
    observed=json.loads(run.stdout)
    baseline=json.loads(files['test-results.json'])
    assert observed['task']==task_id and observed['classification']=='MODEL_ORACLE_ONLY'
    assert observed['results']==baseline['results']
    assert all(r['verdict'] in ('PASS_MODEL','NEGATIVE_REJECTED') for r in observed['results'])
    for row in observed['results']:
        if row['verdict']=='NEGATIVE_REJECTED':
            assert row['expected'].keys()==row['observed'].keys()
            assert row['expected']!=row['observed']
    result={'task':task_id,'runtime': observed['python'],'command':'python3 -I -B test_oracles.py',
            'scope':'MODEL_ORACLE_ONLY','original_status':'awaiting_review',
            'prior_evidence_tasks':record['prior_evidence_tasks'],'required_task_dependencies':record['dependencies'],
            'criteria':record['acceptance'],'state_register_path':RECORD,
            'input_sha256':hashes,'replay_output_sha256':sha(run.stdout),
            'exact_results_match':True,'counts':summary(observed),'cases':observed['results']}
    if suffix=='R01-04':
        result['historical_comparison']=historical_hls(root,evidence)
    if suffix=='R02-04':
        result['authenticated_static_routines']=bridge_source_comparison(root,evidence)
    return result

def main():
    root=Path(sys.argv[1]).resolve()
    out=Path(sys.argv[2]).resolve()
    revision=git(root,'rev-parse',BASE).decode().strip()
    expected={f'XPR-TSK-ASIS-{suffix}' for suffix in FAMILIES}
    source=git(root,'show',f'{revision}:{RECORD}')
    found=[obj for obj in objects(json.loads(source)) if obj.get('id') in expected and 'acceptance' in obj]
    assert {obj['id'] for obj in found}==expected and len(found)==len(expected)
    results=[run_one(root,out,revision,obj) for obj in found]
    (out/'model-replay-dictamen.json').write_text(json.dumps(dict(revision=revision,execution_register_sha256=sha(source),tasks=results),ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print(json.dumps({r['task']:r['counts'] for r in results},indent=2))

if __name__=='__main__':
    main()

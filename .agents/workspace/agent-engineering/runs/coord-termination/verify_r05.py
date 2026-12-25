import sys, subprocess, json, hashlib
from pathlib import Path
r,l=map(Path,sys.argv[1:])
def git(*args): return subprocess.check_output(['git','-C',r,*args])
def sha(b): return hashlib.sha256(b).hexdigest()
base=git('rev-parse','6d0781c').decode().strip()
prefix='.agents/workspace/audio-equivalence/runs/w01-as-is-0003/XPR-TSK-ASIS-R05-04/'
def read(p): return git('show',base+':'+prefix+p)
e=json.loads(read('evidence.json'))
ids={}
for name,key in [('fixtures.json','fixtures_sha256'),('test_oracles.py','model_sha256')]:
 raw=read(name); ids[name]=sha(raw); assert ids[name]==e['preexecution'][key]; (l/name).write_bytes(raw)
paths={}
for i in e['historical_evidence']:
 raw=git('show',i['revision']+':'+i['path'])
 assert len(raw)==i['bytes'] and sha(raw)==i['sha256']
 paths[i['id']]=i
d=e['extra']['desktop_original']
path='research/runs/worker02/inc-0001/bridge_audio_resources.json'
raw=git('show',base+':'+path)
assert len(raw)==d['bytes'] and sha(raw)==d['sha256'] and json.loads(raw)==d['data']
result=subprocess.run([sys.executable,'-I','-B','test_oracles.py'],cwd=l,capture_output=True,timeout=8,check=True)
(l/'replay.json').write_bytes(result.stdout)
parsed=json.loads(result.stdout)
assert parsed['results']==json.loads(read('test-results.json'))['results']
cases=parsed['results']
assert len(cases)==8 and sum(i['verdict']=='PASS_MODEL' for i in cases)==7
neg=next(i for i in cases if i['verdict']=='NEGATIVE_REJECTED')
assert neg['expected'].keys()==neg['observed'].keys() and neg['expected']!=neg['observed']
assert json.loads(read('execution-state.json'))['state']=='awaiting_review'
report=dict(base=base,task=parsed['task'],scope=parsed['classification'],model_artifact_candidate_qualified=True,product_accepted=False,original_state='awaiting_review', command='python3 -I -B test_oracles.py',runtime=parsed['python'],hashes=ids,history=paths,desktop=dict(path=path,sha256=sha(raw),outputs=6,distinct_pids=6,spanish_language_codes=2,medium_recovered=False),replay_sha256=sha(result.stdout),cases=cases,boundary='SEM-03/04: identidad causal, PMT nativa y salida audible no observadas. Sin C#, FFmpeg ni Roku físico.')
(l/'report.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')

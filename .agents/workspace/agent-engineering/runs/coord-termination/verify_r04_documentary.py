import json, hashlib, subprocess, re, sys
from pathlib import Path
def git(*a): return subprocess.check_output(['git',*a])
def sha(b): return hashlib.sha256(b).hexdigest()
base=git('rev-parse','6d0781c').decode().strip()
def show(path,rev=base): return git('show',rev+':'+path)
task='XPR-TSK-ASIS-R04-03'
prefix='.agents/workspace/resource-lifecycle/runs/w01-as-is-0002/'+task+'/'
m=json.loads(show(prefix+'manifest.json')); e=json.loads(show(prefix+'evidence.json'))
assert m['scope']==prefix and m['task']==task
for x in m['entries']:
 assert x['path'].startswith(prefix)
 b=show(x['path']); assert len(b)==x['size_bytes'] and sha(b)==x['sha256']
for x in e['historical_evidence']:
 b=show(x['path'],x['revision']); assert len(b)==x['bytes'] and sha(b)==x['sha256']
for x in e['source_localizers'].values():
 b=show(x['path'],x['source_revision']); a,z=x['lines']; excerpt=b''.join(b.splitlines(keepends=True)[a-1:z])
 assert sha(b)==x['source_sha256'] and sha(excerpt)==x['routine_sha256']
f=e['historical_checks']['historical_diff']
for side in ['old','current']:
 rev=f[side+'_revision']; b=show(f['path'],rev if side=='old' else e['source_localizers'][f['path']+'::ReadVodRange']['source_revision'])
 routine=re.search(rb'^function ReadVodRange\(.*?^end function\n',b,re.M|re.S)[0]
 assert sha(routine)==f[side+'_routine_sha256'],side
assert sha(show(prefix+'read-vod-range-historical.diff.txt'))==f['diff_sha256']
obs={i['id'].split('-')[0]:i for i in e['historical_checks']['header_observations']}
assert all(not obs[k]['accepted'] for k in ['H04','H08','H12','H13'])
assert all(obs[k]['accepted'] for k in ['H02','H03','H05','H11'])
assert obs['H08']['cancelCalls']==1
state=json.loads(show(prefix+'execution-state.json'))
assert state['state']=='awaiting_review'
report=dict(base=base,task=task,manifest_sha256=sha(show(prefix+'manifest.json')),manifest_entries=m['entries'],historical_evidence=e['historical_evidence'],authenticated_routines=len(e['source_localizers']),historical_diff=f,header_observations=obs,scope='documentary_static_only',original_status=state['state'],ready=dict(required_dependencies=[],prior_sources=['R04-01','R04-02'],authority='existing_dispatch_conditional_not_new; coordination documentary review only'),limitations='93 s partial estimate, no strong identity inferred, no execution or confirmation of physical cleanup.')
Path(sys.argv[1]).write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
